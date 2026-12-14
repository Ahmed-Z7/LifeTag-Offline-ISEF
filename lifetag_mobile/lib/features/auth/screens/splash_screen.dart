import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/persistence/persistence_service.dart';
import '../../../providers/providers.dart';
import '../../emergency/providers/emergency_provider.dart';
import '../providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // Check immediately if launched/woken by a lockscreen or closed-app SOS alarm
    final launchEmergency =
        await ref.read(notificationServiceProvider).getLaunchEmergency();
    if (launchEmergency != null && mounted) {
      await ref
          .read(emergencyNotifierProvider.notifier)
          .setActiveSession(launchEmergency);
      if (!mounted) return;
      context.go('/emergency-alarm', extra: launchEmergency);
      return;
    }

    // Artificial delay for branding/splash
    await Future.delayed(const Duration(seconds: 2));
    
    if (!mounted) return;

    final persistence = ref.read(persistenceServiceProvider);
    final token = persistence.getToken();

    if (token != null) {
      // Session exists, go to home
      context.go('/');
    } else {
      // First time or logged out, check if onboarding was seen
      final prefs = ref.read(sharedPreferencesProvider);
      final hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;
      
      if (hasSeenOnboarding) {
        context.go('/welcome');
      } else {
        await prefs.setBool('has_seen_onboarding', true);
        context.go('/onboarding');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0062FF),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // White version of logo or text
            const Text(
              'Life Tag',
              style: TextStyle(
                color: Colors.white,
                fontSize: 42,
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
