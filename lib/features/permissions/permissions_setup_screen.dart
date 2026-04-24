import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/native_monitoring_bridge.dart';

/// Full-screen mandatory setup gate shown when Usage Access or
/// Accessibility Service is not yet granted.
/// Cannot be dismissed — "Continue" is only enabled once both are granted.
class PermissionsSetupScreen extends StatefulWidget {
  const PermissionsSetupScreen({super.key});

  @override
  State<PermissionsSetupScreen> createState() => _PermissionsSetupScreenState();
}

class _PermissionsSetupScreenState extends State<PermissionsSetupScreen>
    with WidgetsBindingObserver {
  bool _usageGranted = false;
  bool _accessibilityEnabled = false;
  bool _batteryIgnored = false;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkAll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-check every time the user comes back from the system settings screen.
    if (state == AppLifecycleState.resumed) {
      _checkAll();
    }
  }

  Future<void> _checkAll() async {
    setState(() => _checking = true);
    final results = await Future.wait([
      NativeMonitoringBridge.checkUsageAccess(),
      NativeMonitoringBridge.checkAccessibilityEnabled(),
      NativeMonitoringBridge.checkBatteryOptimizationIgnored(),
    ]);
    if (!mounted) return;
    setState(() {
      _usageGranted          = results[0];
      _accessibilityEnabled  = results[1];
      _batteryIgnored        = results[2];
      _checking              = false;
    });

    // All three granted — pop automatically so home screen is revealed.
    if (_allGranted) {
      if (mounted) Navigator.of(context).pop();
    }
  }

  bool get _allGranted =>
      _usageGranted && _accessibilityEnabled && _batteryIgnored;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Block the hardware back button — user must grant permissions.
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF2D1B69),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ──────────────────────────────────────────────
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7A5AF8).withOpacity(0.35),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'SmartScreens Kids',
                    style: TextStyle(
                      color: Color(0xFFD4C8FF),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'One-time setup',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your parent needs these two permissions\nto keep you safe and track screen time.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.65),
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 40),

                // ── Permission rows ──────────────────────────────────────
                _PermissionRow(
                  icon: Icons.bar_chart_rounded,
                  title: 'Screen Time Access',
                  description:
                      'Lets the app read how long each app is used each day.',
                  granted: _usageGranted,
                  checking: _checking,
                  onTap: () async {
                    HapticFeedback.lightImpact();
                    await NativeMonitoringBridge.openUsageAccessSettings();
                  },
                ),
                const SizedBox(height: 16),
                _PermissionRow(
                  icon: Icons.accessibility_new_rounded,
                  title: 'Accessibility Access',
                  description:
                      'Lets the app close a blocked app when your parent restricts it.',
                  granted: _accessibilityEnabled,
                  checking: _checking,
                  onTap: () async {
                    HapticFeedback.lightImpact();
                    await NativeMonitoringBridge.openAccessibilitySettings();
                  },
                ),
                const SizedBox(height: 16),
                _PermissionRow(
                  icon: Icons.battery_charging_full_rounded,
                  title: 'Always Stay On',
                  description:
                      'Keeps the app running in the background so parental controls never pause.',
                  granted: _batteryIgnored,
                  checking: _checking,
                  onTap: () async {
                    HapticFeedback.lightImpact();
                    await NativeMonitoringBridge
                        .requestBatteryOptimizationExemption();
                  },
                ),

                const Spacer(),

                // ── Status note ──────────────────────────────────────────
                if (!_checking && !_allGranted)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: Colors.white.withOpacity(0.45),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tap a row above → enable SmartScreens → press Back.',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.45),
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // ── Continue button ──────────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    opacity: _allGranted ? 1.0 : 0.35,
                    child: ElevatedButton(
                      onPressed: _allGranted
                          ? () {
                              HapticFeedback.mediumImpact();
                              Navigator.of(context).pop();
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7A5AF8),
                        disabledBackgroundColor: const Color(0xFF7A5AF8),
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: _checking
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _allGranted ? 'All done — Continue' : 'Enable both above to continue',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Individual permission row ──────────────────────────────────────────────────

class _PermissionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool granted;
  final bool checking;
  final VoidCallback onTap;

  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    required this.checking,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: granted ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: granted
              ? const Color(0xFF1A3A2A)
              : const Color(0xFF3D2A6B),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: granted
                ? const Color(0xFF2ECC71).withOpacity(0.5)
                : const Color(0xFF7A5AF8).withOpacity(0.4),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            // Icon circle
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: granted
                    ? const Color(0xFF2ECC71).withOpacity(0.15)
                    : const Color(0xFF7A5AF8).withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: granted ? const Color(0xFF2ECC71) : const Color(0xFFB09FFF),
                size: 24,
              ),
            ),
            const SizedBox(width: 14),

            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    description,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.55),
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Status
            checking
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFB09FFF),
                    ),
                  )
                : granted
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xFF2ECC71),
                        size: 26,
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF7A5AF8),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Enable',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
          ],
        ),
      ),
    );
  }
}
