// Streak-at-risk banner — surfaces the Phase H backend signal.
//
// Self-loads the kid's streaks, checks if any is in the 36–47h idle window
// (about to break at 48h), and renders a pulsing amber banner with
// remaining hours. Dismissed silently when no streak is at risk.

import 'package:flutter/material.dart';

import '../data/bonding_api.dart';
import '../models/bonding_models.dart';
import 'bond_design.dart';

class StreakWarningBanner extends StatefulWidget {
  const StreakWarningBanner({super.key, required this.pairingId});
  final String pairingId;

  @override
  State<StreakWarningBanner> createState() => _StreakWarningBannerState();
}

class _StreakWarningBannerState extends State<StreakWarningBanner>
    with SingleTickerProviderStateMixin {
  final _api = BondingApi();
  late final AnimationController _pulse;
  FamilyStreak? _atRisk;
  int _hoursLeft = 0;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _load();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (widget.pairingId.isEmpty) return;
    final streaks = await _api.streaksFor(widget.pairingId);
    if (!mounted) return;
    final now = DateTime.now();
    FamilyStreak? candidate;
    int? bestHours;
    for (final s in streaks) {
      if (s.currentCount <= 0) continue;
      final last = s.lastActivityAt;
      if (last == null) continue;
      final idle = now.difference(last);
      if (idle < const Duration(hours: 36) || idle >= const Duration(hours: 48)) {
        continue;
      }
      final hoursLeft = 48 - idle.inHours;
      if (bestHours == null || hoursLeft < bestHours) {
        bestHours = hoursLeft;
        candidate = s;
      }
    }
    if (!mounted) return;
    setState(() {
      _atRisk = candidate;
      _hoursLeft = bestHours ?? 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = _atRisk;
    if (s == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (_, __) {
          final pulse = (_pulse.value * 0.20) + 0.80;
          return Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  BondPalette.amber.withOpacity(pulse),
                  BondPalette.amberDark.withOpacity(pulse),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: BondPalette.amber.withOpacity(0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.22),
                    shape: BoxShape.circle,
                  ),
                  child: const Text('⏰', style: TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Streak about to break!',
                        style: BondText.title(size: 14, color: Colors.white),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Save your ${s.currentCount}-day ${_streakLabel(s.streakType)} streak — $_hoursLeft h left',
                        style: BondText.body(
                          size: 12,
                          color: Colors.white.withOpacity(0.95),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _streakLabel(String type) {
    switch (type) {
      case 'SYNC_DAY':         return 'sync';
      case 'KINDNESS_ACT':     return 'kindness';
      case 'CO_ADVENTURE_WIN': return 'quest';
      default:                 return type.toLowerCase();
    }
  }
}
