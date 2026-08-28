import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/ui_state_provider.dart';
import '../screens/onboarding/welcome_screen.dart';
import '../screens/onboarding/watch_pairing_screen.dart';
import '../screens/onboarding/puck_pairing_screen.dart';
import '../screens/onboarding/baseline_setup_screen.dart';
import '../screens/onboarding/emergency_contacts_screen.dart';
import '../screens/onboarding/meshtastic_setup_screen.dart';
import '../screens/onboarding/region_language_screen.dart';
import '../screens/onboarding/puck_placement_screen.dart';
import '../screens/home/home_dashboard.dart';
import '../screens/health/health_detail.dart';
import '../screens/health/risk_history.dart';
import '../screens/environment/environment_screen.dart';
import '../screens/voice/voice_assistant_screen.dart';
import '../screens/community/community_tab.dart';
import '../screens/community/meshtastic_channel.dart';
import '../screens/reminders/reminders_screen.dart';
import '../screens/reminders/add_reminder.dart';
import '../screens/device/device_panel.dart';
import '../screens/emergency/emergency_screen.dart';
import '../screens/emergency/sos_confirmation.dart';
import '../screens/privacy/privacy_center.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/settings/language_picker.dart';
import '../utils/constants.dart';

class ScaffoldWithBottomNav extends StatelessWidget {
  const ScaffoldWithBottomNav({
    required this.child,
    super.key,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final uiState = context.watch<UIStateProvider>();
    
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: uiState.currentIndex,
        onDestinationSelected: (index) {
          uiState.setIndex(index);
          switch (index) {
            case 0:
              context.go('/home');
              break;
            case 1:
              context.go('/health');
              break;
            case 2:
              context.go('/community');
              break;
            case 3:
              context.go('/settings');
              break;
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: AppStrings.home,
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_outline),
            selectedIcon: Icon(Icons.favorite),
            label: AppStrings.health,
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: AppStrings.community,
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: AppStrings.settings,
          ),
        ],
      ),
    );
  }
}

final appRouter = GoRouter(
  initialLocation: '/onboarding',
  routes: [
    // Onboarding flow
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const WelcomeScreen(),
    ),
    GoRoute(
      path: '/onboarding/watch',
      builder: (context, state) => const WatchPairingScreen(),
    ),
    GoRoute(
      path: '/onboarding/puck',
      builder: (context, state) => const PuckPairingScreen(),
    ),
    GoRoute(
      path: '/onboarding/baseline',
      builder: (context, state) => const BaselineSetupScreen(),
    ),
    GoRoute(
      path: '/onboarding/emergency',
      builder: (context, state) => const EmergencyContactsScreen(),
    ),
    GoRoute(
      path: '/onboarding/meshtastic',
      builder: (context, state) => const MeshtasticSetupScreen(),
    ),
    GoRoute(
      path: '/onboarding/region',
      builder: (context, state) => const RegionLanguageScreen(),
    ),
    GoRoute(
      path: '/onboarding/placement',
      builder: (context, state) => const PuckPlacementScreen(),
    ),
    
    // Main app with bottom nav
    ShellRoute(
      builder: (context, state, child) => ScaffoldWithBottomNav(child: child),
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const HomeDashboard(),
        ),
        GoRoute(
          path: '/health',
          builder: (context, state) => const HealthDetailScreen(),
          routes: [
            GoRoute(
              path: 'history',
              builder: (context, state) => const RiskHistoryScreen(),
            ),
          ],
        ),
        GoRoute(
          path: '/community',
          builder: (context, state) => const CommunityTab(),
          routes: [
            GoRoute(
              path: 'meshtastic',
              builder: (context, state) => const MeshtasticChannelScreen(),
            ),
          ],
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen(),
          routes: [
            GoRoute(
              path: 'language',
              builder: (context, state) => const LanguagePickerScreen(),
            ),
          ],
        ),
      ],
    ),
    
    // Additional screens without bottom nav
    GoRoute(
      path: '/environment',
      builder: (context, state) => const EnvironmentScreen(),
    ),
    GoRoute(
      path: '/voice',
      builder: (context, state) => const VoiceAssistantScreen(),
    ),
    GoRoute(
      path: '/reminders',
      builder: (context, state) => const RemindersScreen(),
      routes: [
        GoRoute(
          path: 'add',
          builder: (context, state) => const AddReminderScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/device',
      builder: (context, state) => const DevicePanelScreen(),
    ),
    GoRoute(
      path: '/emergency',
      builder: (context, state) => const EmergencyScreen(),
      routes: [
        GoRoute(
          path: 'confirm',
          builder: (context, state) => const SOSConfirmationScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/privacy',
      builder: (context, state) => const PrivacyCenterScreen(),
    ),
  ],
);
