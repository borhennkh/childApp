import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'core/services/auth_service.dart';
import 'features/pairing/child_pairing_screen.dart';
import 'features/home/home_screen.dart';

/// Main application widget
/// Educational app with professional theming and onboarding flow
class SmartChildhoodApp extends StatelessWidget {
  const SmartChildhoodApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SmartScreens Kids',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      home: Consumer<AuthService>(
        builder: (context, authService, child) {
          // Show loading screen while checking auth state
          if (authService.isLoading) {
            return Scaffold(
              body: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.gradientStart,
                      AppTheme.gradientEnd,
                    ],
                  ),
                ),
                child: const Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                  ),
                ),
              ),
            );
          }
          
          // Show pairing screen if not authenticated
          // Show home screen if authenticated
          return authService.isAuthenticated
              ? const HomePage()
              : const ChildPairingScreen();
        },
      ),
    );
  }
}

