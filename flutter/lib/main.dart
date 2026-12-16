import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'theme.dart';
import 'app_controller.dart';
import 'ef/marks.dart';
import 'ef/tokens.dart';
import 'logic/i18n.dart';
import 'pages/home_page.dart';
import 'pages/records_page.dart';
import 'pages/stats_page.dart';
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

class _HourCatAppState extends State<HourCatApp> {
  final AppController _controller = AppController();

  @override
  void initState() {
    super.initState();
    _controller.init();
  }

  @override
  void dispose() {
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

class RootPage extends StatelessWidget {
  final AppController controller;
  const RootPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = EndShiftColors.of(context);
    final overlay = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: c.panel,
      statusBarIconBrightness: c.isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: c.isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarIconBrightness:
          c.isDark ? Brightness.light : Brightness.dark,
    );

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
              body: IndexedStack(
                index: controller.tabIndex,
                children: [
                  HomePage(controller: controller),
                  RecordsPage(controller: controller),
                  StatsPage(controller: controller),
                  SettingsPage(controller: controller),
                ],
              ),
              bottomNavigationBar: _buildIndustrialBottomBar(context, c),
            ),
    );
  }

  /// 固定式终末地工业底栏（含底部 SafeArea + 1px 顶线 + 选中项单亮色切角）
  Widget _buildIndustrialBottomBar(BuildContext context, EndShiftColors c) {
    final tr = S.of(context);
    final items = [
      ('01', 'CLOCK', tr.navClock),
      ('02', 'LOGS', tr.navLogs),
      ('03', 'STATS', tr.navStats),
      ('04', 'SETUP', tr.navSettings),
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
          child: Row(
            children: List.generate(items.length, (i) {
              final selected = controller.tabIndex == i;
              final (idx, en, label) = items[i];
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => controller.setTab(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    curve: Ef.mech,
                    height: 48,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: selected
                        ? ShapeDecoration(
                            color: c.signal,
                            shape: efCut(br: Ef.cutSmall),
                          )
                        : const BoxDecoration(color: Colors.transparent),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$idx // $en',
                          style: EfMono.tag(
                            8.5,
                            weight: FontWeight.w800,
                            color: selected ? c.onSignal : c.ink2,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: EfType.ui(
                            12.5,
                            weight: selected ? 700 : 500,
                            color: selected ? c.onSignal : c.ink,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
