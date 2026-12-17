import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'theme.dart';
import 'app_controller.dart';
import 'ef/marks.dart';
import 'ef/tokens.dart';
import 'ef/niri_motion.dart';
import 'logic/i18n.dart';
import 'pages/home_page.dart';
import 'pages/work_hub_page.dart';
import 'pages/finance_hub_page.dart';
import 'pages/settings_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const HourCatApp());
}

class HourCatApp extends StatefulWidget {
  const HourCatApp({super.key});

  @override
  State<HourCatApp> createState() => _HourCatAppState();
}

class _HourCatAppState extends State<HourCatApp> with WidgetsBindingObserver {
  final AppController _controller = AppController();
  String _themeVariant = '';
  Locale? _appLocale;
  late final Widget _rootPage = RootPage(controller: _controller);

  @override
  void initState() {
    super.initState();
    _themeVariant = _controller.themeVariant;
    _appLocale = _controller.appLocale;
    _controller.addListener(_onAppConfigChanged);
    WidgetsBinding.instance.addObserver(this);
    _controller.init();
  }

  void _onAppConfigChanged() {
    if (!mounted) return;
    if (_controller.themeVariant != _themeVariant ||
        _controller.appLocale != _appLocale) {
      setState(() {
        _themeVariant = _controller.themeVariant;
        _appLocale = _controller.appLocale;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _controller.loaded) {
      _controller.checkAutoClockIn();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onAppConfigChanged);
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeTheme = AppTheme.forVariant(_themeVariant);

    return MaterialApp(
      title: S.appName,
      debugShowCheckedModeBanner: false,
      scrollBehavior: const NiriScrollBehavior(),
      theme: activeTheme,
      darkTheme: activeTheme,
      themeMode: ThemeMode.light,
      locale: _appLocale,
      supportedLocales: const [
        Locale('en', 'US'),
        Locale('zh', 'CN'),
        Locale('zh', 'TW'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // 全局强制 24 小时制
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
      home: _rootPage,
    );
  }
}

class RootPage extends StatefulWidget {
  final AppController controller;
  const RootPage({super.key, required this.controller});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  late final ValueNotifier<double> _cameraPos;
  late final List<Widget> _tabPages;

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    _cameraPos = ValueNotifier<double>(c.tabIndex.toDouble());
    // Cache tab subtrees with targeted rebuild guards so swiping tabs or
    // opening sub-modules never rebuilds untouched sibling tabs.
    _tabPages = [
      _TabRebuildGuard<int>(
        controller: c,
        selector: (ctrl) => ctrl.dataRevision,
        builder: (_, ctrl) => HomePage(controller: ctrl),
      ),
      _TabRebuildGuard<(int, int, bool)>(
        controller: c,
        selector: (ctrl) =>
            (ctrl.dataRevision, ctrl.workModule, ctrl.tabIndex == 1),
        builder: (_, ctrl) => WorkHubPage(controller: ctrl),
      ),
      _TabRebuildGuard<(int, int, bool)>(
        controller: c,
        selector: (ctrl) =>
            (ctrl.dataRevision, ctrl.financeModule, ctrl.tabIndex == 2),
        builder: (_, ctrl) => FinanceHubPage(controller: ctrl),
      ),
      _TabRebuildGuard<int>(
        controller: c,
        selector: (ctrl) => ctrl.dataRevision,
        builder: (_, ctrl) => SettingsPage(controller: ctrl),
      ),
    ];
  }

  @override
  void dispose() {
    _cameraPos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final c = EndShiftColors.of(context);
    final overlay = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: c.panel,
      statusBarIconBrightness: c.isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: c.isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarIconBrightness:
          c.isDark ? Brightness.light : Brightness.dark,
    );

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final inSubModule =
            (controller.tabIndex == 1 && controller.workModule != 0) ||
                (controller.tabIndex == 2 && controller.financeModule != 0);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlay,
          child: !controller.loaded
              ? Scaffold(
                  backgroundColor: c.paper,
                  body: Center(
                    child: CircularProgressIndicator(
                      color: c.isDark ? c.signal : c.ink,
                      strokeWidth: 2,
                    ),
                  ),
                )
              : Scaffold(
                  extendBody: false,
                  backgroundColor: c.paper,
                  body: NiriViewportStrip(
                    index: controller.tabIndex,
                    swipeEnabled: !inSubModule,
                    positionNotifier: _cameraPos,
                    dividerColor: c.rule,
                    onIndexChanged: controller.setTab,
                    children: _tabPages,
                  ),
                  bottomNavigationBar: _buildIndustrialBottomBar(context, c),
                ),
        );
      },
    );
  }

  /// 终末地工业底栏 + 类 niri 连续跟随切角指示滑块（与横向视口弹簧 1:1 实时同步）
  Widget _buildIndustrialBottomBar(BuildContext context, EndShiftColors c) {
    final controller = widget.controller;
    final tr = S.of(context);
    final items = [
      (Icons.schedule_sharp, tr.navClock),
      (Icons.work_history_sharp, tr.navWork),
      (Icons.account_balance_wallet_sharp, tr.navFinance),
      (Icons.tune_sharp, tr.navSettings),
    ];

    return Container(
      decoration: BoxDecoration(
        color: c.panel,
        border: Border(top: BorderSide(color: c.rule, width: 1.0)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          child: SizedBox(
            height: 48,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / items.length;
                return ValueListenableBuilder<double>(
                  valueListenable: _cameraPos,
                  builder: (context, pos, _) {
                    final glideStretch = NiriSpring.glide(pos) * 10.0;
                    final pillWidth =
                        (itemWidth - 6.0 + glideStretch).clamp(0.0, constraints.maxWidth);
                    final pillLeft = ((pos * itemWidth) + 3.0 - glideStretch * 0.5)
                        .clamp(0.0, constraints.maxWidth - pillWidth);
                    return Stack(
                      children: [
                        // 连续滑动的切角高亮指示块
                        Positioned(
                          left: pillLeft,
                          top: 0,
                          bottom: 0,
                          width: pillWidth,
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              color: c.signal,
                              shape: efCut(br: Ef.cutSmall),
                            ),
                          ),
                        ),
                        // 四个底栏交互热区（图标与文字随视口距离平滑插值色彩）
                        Row(
                          children: List.generate(items.length, (i) {
                            final (icon, label) = items[i];
                            final proximity =
                                (1.0 - (pos - i).abs()).clamp(0.0, 1.0);
                            final iconColor =
                                Color.lerp(c.ink2, c.onSignal, proximity)!;
                            final labelColor =
                                Color.lerp(c.ink, c.onSignal, proximity)!;
                            final selected = proximity > 0.5;
                            return Expanded(
                              child: EfPressScale(
                                pressedScale: 0.93,
                                onTap: () {
                                  if (controller.tabIndex != i) {
                                    HapticFeedback.selectionClick();
                                    controller.setTab(i);
                                  }
                                },
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      icon,
                                      size: 18,
                                      color: iconColor,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: EfType.ui(
                                        11.5,
                                        weight: selected ? 800 : 600,
                                        color: labelColor,
                                        height: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Rebuilds its child tab only when [selector] produces a new value.
class _TabRebuildGuard<T> extends StatefulWidget {
  final AppController controller;
  final T Function(AppController c) selector;
  final Widget Function(BuildContext context, AppController c) builder;

  const _TabRebuildGuard({
    required this.controller,
    required this.selector,
    required this.builder,
  });

  @override
  State<_TabRebuildGuard<T>> createState() => _TabRebuildGuardState<T>();
}

class _TabRebuildGuardState<T> extends State<_TabRebuildGuard<T>> {
  late T _value;

  @override
  void initState() {
    super.initState();
    _value = widget.selector(widget.controller);
    widget.controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(covariant _TabRebuildGuard<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      _value = widget.selector(widget.controller);
      widget.controller.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    final next = widget.selector(widget.controller);
    if (next != _value) {
      setState(() => _value = next);
    }
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, widget.controller);
}
