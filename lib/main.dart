import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart'; 
import 'providers/budget_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/add_transaction_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/home_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/budgets_screen.dart';
import 'screens/welcome_screen.dart'; 
import 'providers/currency_provider.dart';
import 'services/notification_service.dart';
import 'providers/gamification_provider.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
//flutter build apk --release

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  // notification
  await NotificationService.init();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();

  try {
    await Firebase.initializeApp();
  } catch (e) {
    print("Firebase is not fully configured yet.");
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => BudgetProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => CurrencyProvider()),
        ChangeNotifierProvider(create: (_) => GamificationProvider()),
      ],
      child: const BudgetWiseApp(),
    ),
  );
}

class BudgetWiseApp extends StatefulWidget {
  const BudgetWiseApp({super.key});

  @override
  State<BudgetWiseApp> createState() => _BudgetWiseAppState();
}

class _BudgetWiseAppState extends State<BudgetWiseApp> {
  bool? _isFirstRun;

  @override
  void initState() {
    super.initState();
    _checkFirstRun();
  }

  // welcome first load
  Future<void> _checkFirstRun() async {
    final prefs = await SharedPreferences.getInstance();
    
    setState(() {
      _isFirstRun = prefs.getBool('isFirstRun') ?? true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    if (_isFirstRun == null) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    return MaterialApp(
      title: 'BudgetWise', 
      debugShowCheckedModeBanner: false,

      theme: themeProvider.currentThemeData, 
      
      home: _isFirstRun! ? const WelcomeScreen() : const HomePage(),
    );
  }
}

// home page
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0; 

  // bottom bar
  static const List<Widget> _pages = <Widget>[
    HomeScreen(), 
    AnalyticsScreen(), 
    BudgetsScreen(), 
    SettingsScreen(), 
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final navBarColor = Theme.of(context).cardColor;
    final activeColor = Theme.of(context).primaryColor;
    final inactiveColor = Colors.grey;

    return Scaffold(
      body: _pages.elementAt(_selectedIndex),
      
      // add transaction button
      floatingActionButton: SizedBox(
        height: 65, 
        width: 65,  
        child: FloatingActionButton(
          onPressed: () {
            // open transaction screen 
            Navigator.push(context, MaterialPageRoute(builder: (context) => const AddTransactionScreen()));
          },
          backgroundColor: activeColor, 
          elevation: 8,
          shape: const CircleBorder(),
          child: const Icon(
            Icons.add, 
            color: Colors.white, 
            size: 36, 
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked, 
      
      // bottom bar 
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(), 
        notchMargin: 8.0, 
        color: navBarColor, 
        elevation: 10,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MaterialButton(
                    minWidth: 80,
                    onPressed: () => _onItemTapped(0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.account_balance_wallet, color: _selectedIndex == 0 ? activeColor : inactiveColor),
                        Text('Home', style: TextStyle(color: _selectedIndex == 0 ? activeColor : inactiveColor, fontSize: 12)),
                      ],
                    ),
                  ),
                  MaterialButton(
                    minWidth: 80,
                    onPressed: () => _onItemTapped(1),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.pie_chart, color: _selectedIndex == 1 ? activeColor : inactiveColor),
                        Text('Analytics', style: TextStyle(color: _selectedIndex == 1 ? activeColor : inactiveColor, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MaterialButton(
                    minWidth: 80,
                    onPressed: () => _onItemTapped(2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.track_changes, color: _selectedIndex == 2 ? activeColor : inactiveColor),
                        Text('Budget', style: TextStyle(color: _selectedIndex == 2 ? activeColor : inactiveColor, fontSize: 12)),
                      ],
                    ),
                  ),
                  MaterialButton(
                    minWidth: 80,
                    onPressed: () => _onItemTapped(3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.settings, color: _selectedIndex == 3 ? activeColor : inactiveColor),
                        Text('Settings', style: TextStyle(color: _selectedIndex == 3 ? activeColor : inactiveColor, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}