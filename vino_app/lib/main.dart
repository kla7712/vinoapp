import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'data/ads_service.dart';
import 'data/purchase_service.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/cellar_screen.dart';
import 'screens/tasting_notes_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/wishlist_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/auth/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
    await initializeDateFormatting('es', null);
    await AdsService.instance.initialize();
    await PurchaseService.instance.initialize();
    runApp(const VinoApp());
  } catch (e) {
    runApp(_ErrorApp(message: e.toString()));
  }
}

class _ErrorApp extends StatelessWidget {
  final String message;
  const _ErrorApp({required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: const Color(0xFF3D0A16),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🍷', style: TextStyle(fontSize: 56)),
                const SizedBox(height: 24),
                const Text(
                  'No se pudo iniciar VinoApp',
                  style: TextStyle(color: Colors.white, fontSize: 20,
                      fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Comprueba tu conexión a internet e inténtalo de nuevo.',
                  style: TextStyle(color: Colors.white60, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(message,
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                    textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class VinoApp extends StatelessWidget {
  const VinoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VinoApp',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const AuthGate(),
    );
  }
}

// Reacciona automáticamente a cambios de sesión de Firebase Auth
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Mientras Firebase verifica la sesión
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _SplashScreen();
        }
        // Usuario autenticado → mostrar app
        if (snapshot.hasData) {
          return const MainNavigation();
        }
        // Sin sesión → mostrar login
        return const LoginScreen();
      },
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.burgundy,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('🍷', style: TextStyle(fontSize: 64)),
            SizedBox(height: 16),
            Text(
              'VinoApp',
              style: TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontFamily: 'Georgia',
                fontWeight: FontWeight.bold,
                letterSpacing: 3,
              ),
            ),
            SizedBox(height: 32),
            CircularProgressIndicator(color: AppTheme.goldLight),
          ],
        ),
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

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomeScreen(),
      const CellarScreen(),
      const WishlistScreen(),
      const TastingNotesScreen(),
      const StatsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(index: _currentIndex, children: pages),
          Positioned(
            left: 20,
            right: 20,
            bottom: 20,
            child: _buildPillNav(),
          ),
        ],
      ),
    );
  }

  static const _navItems = [
    (icon: Icons.explore_outlined,       activeIcon: Icons.explore,       label: 'Catálogo'),
    (icon: Icons.wine_bar_outlined,      activeIcon: Icons.wine_bar,      label: 'Bodega'),
    (icon: Icons.bookmark_border,        activeIcon: Icons.bookmark,      label: 'Deseos'),
    (icon: Icons.edit_note_outlined,     activeIcon: Icons.edit_note,     label: 'Catas'),
    (icon: Icons.bar_chart_outlined,     activeIcon: Icons.bar_chart,     label: 'Stats'),
    (icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Perfil'),
  ];

  Widget _buildPillNav() {
    return Container(
      height: 68,
      decoration: BoxDecoration(
        color: AppTheme.burgundyDark,
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: AppTheme.burgundyDark.withValues(alpha: 0.55),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(_navItems.length, (i) {
          final item = _navItems[i];
          final selected = _currentIndex == i;
          return GestureDetector(
            onTap: () => setState(() => _currentIndex = i),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.gold.withValues(alpha: 0.18)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected ? item.activeIcon : item.icon,
                    color: selected ? AppTheme.goldLight : Colors.white38,
                    size: 22,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.label,
                    style: GoogleFonts.jost(
                      fontSize: 9.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                      color: selected ? AppTheme.goldLight : Colors.white38,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
