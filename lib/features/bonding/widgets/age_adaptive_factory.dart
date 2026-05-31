// AgeAdaptiveWidgetFactory — returns age-appropriate variants of bonding
// widgets per spec Section 7.3:
//   TODDLER (4–6)  → playful, illustrated, low-text
//   JUNIOR  (7–9)  → power-bar style, mild stats
//   TWEEN   (10–12) → progress ring with stats

import 'package:flutter/material.dart';

import '../models/bonding_models.dart';

class AgeAdaptiveWidgetFactory {
  AgeAdaptiveWidgetFactory(this.ageGroup);

  final AgeGroup ageGroup;

  /// Vault tracker variant chosen by age group.
  Widget buildVaultTracker({
    required int current,
    required int target,
    required String description,
    required String reward,
  }) {
    final pct = target == 0 ? 0.0 : (current / target).clamp(0.0, 1.0);
    switch (ageGroup) {
      case AgeGroup.toddler:
        return _ToddlerVault(pct: pct, current: current, target: target, reward: reward);
      case AgeGroup.tween:
        return _TweenVault(pct: pct, current: current, target: target, description: description, reward: reward);
      case AgeGroup.junior:
        return _JuniorVault(pct: pct, current: current, target: target, reward: reward);
    }
  }

  Widget buildBondScoreMeter(int score) {
    switch (ageGroup) {
      case AgeGroup.toddler:
        return _ToddlerBondFlower(score: score);
      case AgeGroup.tween:
        return _TweenBondMeter(score: score);
      case AgeGroup.junior:
        return _JuniorBondMeter(score: score);
    }
  }

  Widget buildStreakDisplay(List<FamilyStreak> streaks) {
    return _StreakPillRow(streaks: streaks, ageGroup: ageGroup);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Vault variants
// ─────────────────────────────────────────────────────────────────────────────

class _ToddlerVault extends StatelessWidget {
  const _ToddlerVault({
    required this.pct, required this.current, required this.target, required this.reward,
  });
  final double pct;
  final int current, target;
  final String reward;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFFFF6E5),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(reward.isEmpty ? 'Family Treasure!' : reward,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            // Big visual: nested boxes that fill up
            SizedBox(
              height: 110, width: 110,
              child: Stack(alignment: Alignment.center, children: [
                Icon(Icons.card_giftcard, size: 100, color: Colors.amber.shade400),
                CircularProgressIndicator(
                  value: pct, strokeWidth: 10,
                  color: Colors.deepOrange, backgroundColor: Colors.amber.shade100,
                ),
              ]),
            ),
            const SizedBox(height: 10),
            Text('$current / $target hugs to open!',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _JuniorVault extends StatelessWidget {
  const _JuniorVault({required this.pct, required this.current, required this.target, required this.reward});
  final double pct;
  final int current, target;
  final String reward;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Family Vault: ${reward.isEmpty ? "..." : reward}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: pct,
              minHeight: 14,
              backgroundColor: Colors.deepPurple.shade50,
              valueColor: const AlwaysStoppedAnimation(Colors.deepPurple),
            ),
            const SizedBox(height: 8),
            Text('$current of $target BondTokens',
                style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }
}

class _TweenVault extends StatelessWidget {
  const _TweenVault({
    required this.pct, required this.current, required this.target,
    required this.description, required this.reward,
  });
  final double pct;
  final int current, target;
  final String description, reward;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            SizedBox(
              width: 88, height: 88,
              child: Stack(alignment: Alignment.center, children: [
                CircularProgressIndicator(
                  value: pct, strokeWidth: 8,
                  color: Colors.indigo, backgroundColor: Colors.indigo.shade50,
                ),
                Text('${(pct * 100).round()}%',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ]),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(reward.isEmpty ? 'Family Vault' : reward,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(description, style: const TextStyle(color: Colors.black54, fontSize: 13)),
                  ],
                  const SizedBox(height: 6),
                  Text('$current / $target BondTokens',
                      style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bond score variants
// ─────────────────────────────────────────────────────────────────────────────

class _ToddlerBondFlower extends StatelessWidget {
  const _ToddlerBondFlower({required this.score});
  final int score;
  @override
  Widget build(BuildContext context) {
    final petals = (score / 20).round().clamp(1, 5);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.local_florist, color: Colors.pink.shade300, size: 36),
      const SizedBox(width: 6),
      ...List.generate(petals, (_) => const Icon(Icons.favorite, size: 18, color: Colors.pinkAccent)),
    ]);
  }
}

class _JuniorBondMeter extends StatelessWidget {
  const _JuniorBondMeter({required this.score});
  final int score;
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      const Icon(Icons.favorite, color: Colors.red, size: 18),
      const SizedBox(width: 6),
      Expanded(
        child: LinearProgressIndicator(
          value: (score / 100).clamp(0, 1),
          minHeight: 10,
          valueColor: const AlwaysStoppedAnimation(Colors.redAccent),
          backgroundColor: Colors.red.shade50,
        ),
      ),
      const SizedBox(width: 6),
      Text('$score', style: const TextStyle(fontWeight: FontWeight.bold)),
    ]);
  }
}

class _TweenBondMeter extends StatelessWidget {
  const _TweenBondMeter({required this.score});
  final int score;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [
          const Icon(Icons.favorite, color: Colors.red),
          const SizedBox(width: 8),
          Text('BondScore  $score / 100',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(score >= 70 ? 'Reward soon!' : 'Keep going',
                style: const TextStyle(fontSize: 12)),
          ),
        ]),
      ),
    );
  }
}

class _StreakPillRow extends StatelessWidget {
  const _StreakPillRow({required this.streaks, required this.ageGroup});
  final List<FamilyStreak> streaks;
  final AgeGroup ageGroup;

  @override
  Widget build(BuildContext context) {
    final emojiOf = <String, IconData>{
      'SYNC_DAY': Icons.sync,
      'KINDNESS_ACT': Icons.favorite_border,
      'CO_ADVENTURE_WIN': Icons.celebration,
    };
    return Wrap(
      spacing: 8,
      children: streaks.map((s) {
        return Chip(
          avatar: Icon(emojiOf[s.streakType] ?? Icons.star, size: 18),
          label: Text('${_label(s.streakType)} ×${s.currentCount}'),
        );
      }).toList(),
    );
  }

  String _label(String t) {
    switch (t) {
      case 'SYNC_DAY':
        return 'Sync';
      case 'KINDNESS_ACT':
        return 'Kind';
      case 'CO_ADVENTURE_WIN':
        return 'Quest';
      default:
        return t;
    }
  }
}
