import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme.dart';
import 'app_controller.dart';
import 'pages/home_page.dart';
import 'pages/records_page.dart';
import 'pages/stats_page.dart';
import 'pages/settings_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  ));
  runApp(const HourCatApp());
}

class HourCatApp extends StatelessWidget {
  const HourCatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '工时娘',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const RootPage(),
    );
  }
}

class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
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
        if (!_controller.loaded) {
          return const Scaffold(
            backgroundColor: AppColors.paper,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final pages = [
          HomePage(controller: _controller),
          RecordsPage(controller: _controller),
          StatsPage(controller: _controller),
          SettingsPage(controller: _controller),
        ];
        return Scaffold(
          body: IndexedStack(
            index: _controller.tabIndex,
            children: pages,
          ),
          bottomNavigationBar: _buildBottomBar(),
        );
      },
    );
  }

  Widget _buildBottomBar() {
    const items = [
      (Icons.schedule_outlined, Icons.schedule_rounded, '打卡'),
      (Icons.receipt_long_outlined, Icons.receipt_long_rounded, '记录'),
      (Icons.bar_chart_outlined, Icons.bar_chart_rounded, '统计'),
      (Icons.settings_outlined, Icons.settings_rounded, '设置'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.ink, width: 1.6)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: List.generate(items.length, (i) {
              final selected = _controller.tabIndex == i;
              final (icon, activeIcon, label) = items[i];
              return Expanded(
                child: InkWell(
                  onTap: () => _controller.setTab(i),
                  borderRadius: BorderRadius.circular(10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        decoration: BoxDecoration(
                          color: selected ? AppColors.seaLight : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: selected
                              ? Border.all(color: AppColors.ink, width: 1.4)
                              : null,
                        ),
                        child: Icon(
                          selected ? activeIcon : icon,
                          size: 21,
                          color: selected ? AppColors.ink : AppColors.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                          color: selected ? AppColors.ink : AppColors.inkSoft,
                        ),
                      ),
                    ],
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
