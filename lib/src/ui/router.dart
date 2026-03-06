import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lanshare_pin/src/ui/screens/onboarding_screen.dart';
import 'package:lanshare_pin/src/ui/screens/home_screen.dart';
import 'package:lanshare_pin/src/ui/screens/connect_screen.dart';
import 'package:lanshare_pin/src/ui/screens/remote_browser_screen.dart';
import 'package:lanshare_pin/src/ui/screens/settings_screen.dart';
import 'package:lanshare_pin/src/ui/screens/splash_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/connect/:deviceId',
        builder: (context, state) {
          final deviceId = state.pathParameters['deviceId']!;
          return ConnectScreen(deviceId: deviceId);
        },
      ),
      GoRoute(
        path: '/remote', // Usage: /remote?deviceId=...&path=...
        builder: (context, state) {
           final deviceId = state.uri.queryParameters['deviceId'];
           final path = state.uri.queryParameters['path'] ?? '/';
           return RemoteBrowserScreen(deviceId: deviceId!, path: path);
        },
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});
