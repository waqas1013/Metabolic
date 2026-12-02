import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:metabolic/firebase_options.dart';
import 'package:metabolic/theme/app_theme.dart';
import 'package:metabolic/screens/home_screen.dart';
import 'package:metabolic/screens/history_screen.dart';
import 'package:metabolic/screens/trends_screen.dart';
import 'package:metabolic/screens/reports_screen.dart';
import 'package:metabolic/screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MetabolicApp());
}

class MetabolicApp extends StatelessWidget {
  const MetabolicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Metabolic',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // Still loading auth state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: AppTheme.primary),
              ),
            );
          }

          // User is signed in → show main app
          if (snapshot.hasData) {
            return const MainNavigation();
          }

          // User is not signed in → show login
          return LoginScreen(
            onLoginSuccess: () {
              // StreamBuilder will automatically rebuild when auth state changes
            },
          );
        },
      ),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  final _historyKey = GlobalKey<HistoryScreenState>();
  final _trendsKey = GlobalKey<TrendsScreenState>();
  final _reportsKey = GlobalKey<ReportsScreenState>();

  void _onEntrySaved() {
    _historyKey.currentState?.refresh();
    _trendsKey.currentState?.refresh();
    _reportsKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: [
            HomeScreen(onEntrySaved: _onEntrySaved),
            HistoryScreen(key: _historyKey),
            TrendsScreen(key: _trendsKey),
            ReportsScreen(key: _reportsKey),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            border: const Border(
              top: BorderSide(
                color: AppTheme.border,
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.textPrimary.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() => _currentIndex = index);
              // Refresh data when switching tabs
              if (index == 1) {
                _historyKey.currentState?.refresh();
              } else if (index == 2) {
                _trendsKey.currentState?.refresh();
              } else if (index == 3) {
                _reportsKey.currentState?.refresh();
              }
            },
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.fitness_center),
                activeIcon: Icon(Icons.fitness_center),
                label: 'Log',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.history),
                activeIcon: Icon(Icons.history),
                label: 'History',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.show_chart),
                activeIcon: Icon(Icons.show_chart),
                label: 'Trends',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.description),
                activeIcon: Icon(Icons.description),
                label: 'Report',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
