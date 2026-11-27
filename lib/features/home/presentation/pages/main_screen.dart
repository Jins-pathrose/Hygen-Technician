import 'package:flutter/material.dart';
import 'package:hygen_technician/core/di/injection.dart';
import 'package:hygen_technician/features/home/presentation/pages/home_page.dart';
import 'package:hygen_technician/features/leaderboard/presentation/pages/leaderboard_page.dart';
import 'package:hygen_technician/features/profile/presentation/pages/profile_page.dart';
import 'package:hygen_technician/features/tasks/presentation/pages/tasks_page.dart';

class MainScreen extends StatefulWidget {
  final int initialIndex;
  final Widget? taskChecklist;

  const MainScreen({
    super.key,
    this.initialIndex = 0,
    this.taskChecklist,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notificationService.requestPermissions();
      notificationService.registerDeviceToken();
    });
  }

  @override
  void didUpdateWidget(covariant MainScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialIndex != widget.initialIndex) {
      setState(() {
        _currentIndex = widget.initialIndex;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      const HomePage(),
      widget.taskChecklist ?? const TasksPage(),
      const LeaderboardPage(),
      const ProfilePage(),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.assignment), label: 'Tasks'),
          BottomNavigationBarItem(
            icon: Icon(Icons.emoji_events),
            label: 'Leaderboard',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
