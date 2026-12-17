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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.init();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _controller.loaded) {
      _controller.checkAutoClockIn();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final activeTheme = AppTheme.forVariant(_controller.themeVariant);

        return MaterialApp(
          title: S.appName,
          debugShowCheckedModeBanner: false,
          scrollBehavior: const NiriScrollBehavior(),
          theme: activeTheme,
          darkTheme: activeTheme,
          themeMode: ThemeMode.light,
          locale: _controller.appLocale,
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
          home: RootPage(controller: _controller),
        );
      },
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

  @override
  void initState() {
    super.initState();
    _cameraPos = ValueNotifier<double>(widget.controller.tabIndex.toDouble());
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

    final inSubModule = (controller.tabIndex == 1 && controller.workModule != 0) ||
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
                children: [
                  HomePage(controller: controller),
                  WorkHubPage(controller: controller),
                  FinanceHubPage(controller: controller),
                  SettingsPage(controller: controller),
                ],
              ),
              bottomNavigationBar: _buildIndustrialBottomBar(context, c),
            ),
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
                    final frac = (pos - pos.round()).abs();
                    final glideStretch = (frac * 2.0).clamp(0.0, 1.0) * 10.0;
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
