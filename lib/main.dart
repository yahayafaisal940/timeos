// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/notification_service.dart';
import 'theme.dart';
import 'screens/dashboard_screen.dart';
import 'screens/timetable_screen.dart';
import 'screens/projects_screen.dart';
import 'screens/tasks_screen.dart';
import 'screens/earnings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  await NotificationService.instance.init();
  runApp(const TimeOSApp());
}

class TimeOSApp extends StatelessWidget {
  const TimeOSApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TimeOS',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: const MainShell(),
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  final _screens = const [
    DashboardScreen(),
    TimetableScreen(),
    ProjectsScreen(),
    TasksScreen(),
    EarningsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: _index,
          onTap: (i) => setState(() => _index = i),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.grid_view_rounded),                 label: 'Dashboard'),
            BottomNavigationBarItem(icon: Icon(Icons.calendar_month_rounded),             label: 'Timetable'),
            BottomNavigationBarItem(icon: Icon(Icons.folder_rounded),                     label: 'Projects'),
            BottomNavigationBarItem(icon: Icon(Icons.check_circle_outline_rounded),       label: 'Tasks'),
            BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet_rounded),     label: 'Earnings'),
          ],
        ),
      ),
    );
  }
}
