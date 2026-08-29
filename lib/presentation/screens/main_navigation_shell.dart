import 'package:flutter/material.dart';
import '../providers/gwen_app_state.dart';
import 'home_screen.dart';
import 'health_detail_screen.dart';
import 'community_screen.dart';
import 'device_panel_screen.dart';
import 'onboarding_screen.dart';

class MainNavigationShell extends StatefulWidget {
  final GwenAppState appState;

  const MainNavigationShell({
    Key? key,
    required this.appState,
  }) : super(key: key);

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = [];

  @override
  void initState() {
    super.initState();
    _screens.addAll([
      HomeScreen(appState: widget.appState),
      const HealthDetailScreen(),
      const CommunityScreen(),
      DevicePanelScreen(appState: widget.appState),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    // Show onboarding if not completed
    if (!widget.appState.hasCompletedOnboarding) {
      return OnboardingScreen(
        appState: widget.appState,
        onComplete: () {
          setState(() {}); // Rebuild when onboarding completes
        },
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: Column(
        children: [
          _buildUniversalHeader(),
          Expanded(
            child: _screens[_currentIndex],
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildUniversalHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // AI Status Indicator
          _buildAiStatusIndicator(),
          const SizedBox(width: 16),
          
          // Data Sync Badge
          _buildDataSyncBadge(),
          
          const Spacer(),
          
          // Optional: User profile or settings icon
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            color: Colors.white,
            onPressed: () {
              // Navigate to settings
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAiStatusIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: widget.appState.aiMode == AiMode.grokOnline
            ? const Color(0xFF00B4D8).withOpacity(0.15)
            : Colors.orange.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.appState.aiMode == AiMode.grokOnline
              ? const Color(0xFF00B4D8)
              : Colors.orange,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            widget.appState.aiMode == AiMode.grokOnline
                ? Icons.cloud
                : Icons.cloud_off,
            size: 16,
            color: widget.appState.aiMode == AiMode.grokOnline
                ? const Color(0xFF00B4D8)
                : Colors.orange,
          ),
          const SizedBox(width: 6),
          Text(
            widget.appState.aiModeString,
            style: TextStyle(
              color: widget.appState.aiMode == AiMode.grokOnline
                  ? const Color(0xFF00B4D8)
                  : Colors.orange,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataSyncBadge() {
    final syncStatus = widget.appState.formattedSyncStatus;
    final isLive = syncStatus == 'Live';
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isLive
            ? Colors.green.withOpacity(0.15)
            : Colors.grey.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLive ? Colors.green : Colors.grey,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isLive ? Colors.green : Colors.grey,
              shape: BoxShape.circle,
              boxShadow: isLive
                  ? [
                      BoxShadow(
                        color: Colors.green.withOpacity(0.4),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            syncStatus,
            style: TextStyle(
              color: isLive ? Colors.green : Colors.grey,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        border: Border(
          top: BorderSide(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home,
                label: 'Home',
                index: 0,
              ),
              _buildNavItem(
                icon: Icons.favorite_outline,
                activeIcon: Icons.favorite,
                label: 'Health',
                index: 1,
              ),
              _buildNavItem(
                icon: Icons.people_outline,
                activeIcon: Icons.people,
                label: 'Community',
                index: 2,
              ),
              _buildNavItem(
                icon: Icons.devices_outlined,
                activeIcon: Icons.devices,
                label: 'Devices',
                index: 3,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
  }) {
    final isActive = _currentIndex == index;
    final activeColor = const Color(0xFF00B4D8);

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _currentIndex = index;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isActive ? activeIcon : icon,
                color: isActive ? activeColor : Colors.grey,
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? activeColor : Colors.grey,
                  fontSize: 12,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
