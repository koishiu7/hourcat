import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'theme.dart';
import 'app_controller.dart';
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
        return MaterialApp(
          title: S.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: _controller.themeMode,
          locale: _controller.appLocale,
          supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          // 全局强制 24 小时制（所有时间选择器与显示均不出现 AM/PM）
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
    final p = GlassPalette.of(context);
    final overlay = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      statusBarIconBrightness: p.isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: p.isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarIconBrightness:
          p.isDark ? Brightness.light : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: !controller.loaded
          ? Scaffold(
              backgroundColor: p.bgGradient.first,
              body: const Center(child: CircularProgressIndicator()),
            )
          : Scaffold(
              extendBody: true,
              backgroundColor: Colors.transparent,
              body: IndexedStack(
                index: controller.tabIndex,
                children: [
                  HomePage(controller: controller),
                  RecordsPage(controller: controller),
                  StatsPage(controller: controller),
                  SettingsPage(controller: controller),
                ],
              ),
              bottomNavigationBar: _buildFloatingGlassDock(context, p),
            ),
    );
  }

  /// 底部悬浮毛玻璃胶囊导航栏（Floating Glass Pill Dock）
  Widget _buildFloatingGlassDock(BuildContext context, GlassPalette p) {
    final tr = S.of(context);
    final items = [
      (Icons.schedule_outlined, Icons.schedule_rounded, tr.navClock),
      (Icons.receipt_long_outlined, Icons.receipt_long_rounded, tr.navLogs),
      (Icons.bar_chart_outlined, Icons.bar_chart_rounded, tr.navStats),
      (Icons.settings_outlined, Icons.settings_rounded, tr.navSettings),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: p.glassShadow,
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                decoration: BoxDecoration(
                  color: p.glassFillStrong,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.glassBorder, width: 1.0),
                ),
                child: Row(
                  children: List.generate(items.length, (i) {
                    final selected = controller.tabIndex == i;
                    final (icon, activeIcon, label) = items[i];
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => controller.setTab(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            gradient: selected
                                ? LinearGradient(colors: p.ctaGradient)
                                : null,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: p.primary.withValues(alpha: 0.30),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                selected ? activeIcon : icon,
                                size: 19,
                                color: selected ? Colors.white : p.inkSoft,
                              ),
                              if (selected) ...[
                                const SizedBox(width: 5),
                                Text(
                                  label,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
