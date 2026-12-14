import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/providers.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/onboarding_screen.dart';
import '../../features/auth/screens/welcome_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/emergency/screens/emergency_alarm_screen.dart';
import '../../features/emergency/screens/emergency_acknowledge_screen.dart';
import '../../features/emergency/screens/emergency_chat_screen.dart';
import '../../features/emergency/providers/emergency_provider.dart';

class AppRouter {
  static GoRouter router(WidgetRef ref) {
    return GoRouter(
      navigatorKey: ref.read(navigatorKeyProvider),
      initialLocation: '/splash',
      routes: [
        GoRoute(
          path: '/splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => const OnboardingScreen(),
        ),
        GoRoute(
          path: '/welcome',
          builder: (context, state) => const WelcomeScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/',
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen(),
        ),
        GoRoute(
          path: '/emergency-alarm',
          builder: (context, state) {
            final data = state.extra as Map<String, dynamic>;
            return EmergencyAlarmScreen(data: data);
          },
        ),
        GoRoute(
          path: '/emergency-acknowledge',
          builder: (context, state) {
            final data = state.extra as Map<String, dynamic>;
            return EmergencyAcknowledgeScreen(data: data);
          },
        ),
        GoRoute(
          path: '/emergency-chat',
          builder: (context, state) {
            final extraData = state.extra as Map<String, dynamic>?;
            final activeData = ref.read(emergencyNotifierProvider).activeSession;
            final data = extraData ?? activeData;
            if (data == null) {
              return const HomeScreen();
            }
            return EmergencyChatScreen(data: data);
          },
        ),
      ],
    );
  }
}
