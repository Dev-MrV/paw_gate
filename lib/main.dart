import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'core/providers/app_provider.dart';
import 'core/services/notification_service.dart';
import 'core/widgets/app_back_scope.dart';
import 'features/shop/presentation/grooming_shop_view.dart';
import 'features/vet/presentation/doctor_consulting_view.dart';
import 'features/maps/presentation/map_screen.dart';
import 'core/providers/map_provider.dart';
import 'features/forum/presentation/community_forum_view.dart';
import 'features/profile/presentation/profile_view.dart';
import 'features/skin_care/presentation/skin_care_screen.dart';


void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()),
        ChangeNotifierProvider(create: (_) => MapProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Paws Gate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  final List<int> _tabHistory = [];
  final Map<int, bool Function()> _backHandlers = {};
  DateTime? _lastBackPress;

  @override
  void initState() {
    super.initState();
    PhoneNotificationService.instance.setOnTapHandler(_handleNotificationTap);
  }

  @override
  void dispose() {
    PhoneNotificationService.instance.setOnTapHandler(null);
    super.dispose();
  }

  void _handleNotificationTap(String? payload) {
    if (!mounted || payload == null) return;
    final targetIndex = switch (payload) {
      'orders' => 0,
      'vet' || 'vaccines' => 1,
      'settings' => 4,
      _ => null,
    };
    if (targetIndex != null) {
      _selectTab(targetIndex);
    }
  }

  late final List<Widget> _pages = [
    const GroomingShopView(),
    DoctorConsultingView(onBack: _handleUiBack),
    MapScreen(onBack: _handleUiBack),
    CommunityForumView(onBack: _handleUiBack),
    ProfileView(onBack: _handleUiBack),
    BreedScannerScreen(onBack: _handleUiBack),
  ];

  void _registerBackHandler(int tabIndex, bool Function() handler) {
    _backHandlers[tabIndex] = handler;
  }

  void _unregisterBackHandler(int tabIndex) {
    _backHandlers.remove(tabIndex);
  }

  void _selectTab(int index) {
    if (index == _currentIndex) {
      _backHandlers[index]?.call();
      return;
    }
    setState(() {
      if (index == 0) {
        _tabHistory.clear();
      } else {
        _tabHistory.remove(index);
        _tabHistory.add(_currentIndex);
      }
      _currentIndex = index;
      _lastBackPress = null;
    });
  }

  void _handleUiBack() {
    if (_backHandlers[_currentIndex]?.call() ?? false) {
      return;
    }
    _popToPreviousTab();
  }

  bool _popToPreviousTab() {
    if (_currentIndex == 0) return false;
    setState(() {
      _currentIndex = _tabHistory.isNotEmpty ? _tabHistory.removeLast() : 0;
      _lastBackPress = null;
    });
    return true;
  }

  void _handleSystemBack() {
    if (_backHandlers[_currentIndex]?.call() ?? false) {
      return;
    }
    if (_popToPreviousTab()) {
      return;
    }

    final now = DateTime.now();
    if (_lastBackPress == null ||
        now.difference(_lastBackPress!) > const Duration(seconds: 2)) {
      _lastBackPress = now;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Press back again to exit'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      return;
    }
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleSystemBack();
      },
      child: Scaffold(
        body: AppBackScope(
          onRegister: _registerBackHandler,
          onUnregister: _unregisterBackHandler,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (Widget child, Animation<double> animation) {
              // Slide & Fade transition
              final slide = Tween<Offset>(
                begin: const Offset(0.0, 0.05),
                end: Offset.zero,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: slide,
                  child: child,
                ),
              );
            },
            child: Container(
              key: ValueKey<int>(_currentIndex),
              child: _pages[_currentIndex],
            ),
          ),
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: AppTheme.borderGray, width: 1.0),
            ),
          ),
          child: Consumer<AppProvider>(
            builder: (context, provider, child) {
              final cartCount = provider.cart.fold(0, (sum, item) => sum + item.quantity);
              final unreadCount = provider.unreadNotificationsCount;

              return BottomNavigationBar(
                currentIndex: _currentIndex,
                onTap: _selectTab,
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.white,
              selectedItemColor: AppTheme.primaryCharcoal,
              unselectedItemColor: Colors.grey.shade700,
              selectedLabelStyle: AppTheme.headingStyle(fontSize: 11, fontWeight: FontWeight.bold),
              unselectedLabelStyle: AppTheme.bodyStyle(fontSize: 11),
              elevation: 0,
              items: [
                // 1. Grooming Shop
                BottomNavigationBarItem(
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.storefront_outlined),
                      if (cartCount > 0)
                        Positioned(
                          top: -2,
                          right: -8,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(color: AppTheme.brandOrange, shape: BoxShape.circle),
                            constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                            child: Text(
                              '$cartCount',
                              style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  ),
                  activeIcon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.storefront, color: AppTheme.primaryCharcoal),
                      if (cartCount > 0)
                        Positioned(
                          top: -2,
                          right: -8,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(color: AppTheme.brandOrange, shape: BoxShape.circle),
                            constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                            child: Text(
                              '$cartCount',
                              style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  ),
                  label: 'Shop',
                ),

                // 2. Tele-Vet
                const BottomNavigationBarItem(
                  icon: Icon(Icons.medical_services_outlined),
                  activeIcon: Icon(Icons.medical_services, color: AppTheme.primaryCharcoal),
                  label: 'Tele-Vet',
                ),

                // 3. Companion Radar Map
                const BottomNavigationBarItem(
                  icon: Icon(Icons.explore_outlined),
                  activeIcon: Icon(Icons.explore, color: AppTheme.primaryCharcoal),
                  label: 'Radar',
                ),

                // 4. Forum
                const BottomNavigationBarItem(
                  icon: Icon(Icons.forum_outlined),
                  activeIcon: Icon(Icons.forum, color: AppTheme.primaryCharcoal),
                  label: 'Forum',
                ),

                // 5. Profile & Cloud Settings
                BottomNavigationBarItem(
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.settings_outlined),
                      if (unreadCount > 0)
                        Positioned(
                          top: -2,
                          right: -4,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(color: AppTheme.brandOrange, shape: BoxShape.circle),
                          ),
                        ),
                    ],
                  ),
                  activeIcon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.settings, color: AppTheme.primaryCharcoal),
                      if (unreadCount > 0)
                        Positioned(
                          top: -2,
                          right: -4,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(color: AppTheme.brandOrange, shape: BoxShape.circle),
                          ),
                        ),
                    ],
                  ),
                  label: 'Settings',
                ),

                  // 6. AI Breed Scanner
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.document_scanner_outlined),
                    activeIcon: Icon(Icons.document_scanner, color: AppTheme.brandTeal),
                    label: 'AI Scan',
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
