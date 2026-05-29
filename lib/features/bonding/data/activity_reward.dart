// Grants the daily activity reward (reading / drawing / fitness) and shows the
// child a friendly snackbar with the Stars/Gems they earned.
//
// Reward rules (enforced authoritatively by the backend):
//   * First completion of an activity that day  -> +20 Stars
//   * Finishing all three (first time) that day  -> +1 bonus Gem
//   * Later completions                          -> 0 Stars, slight gem chance

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'bonding_repository.dart';

class ActivityReward {
  /// activityType: 'STORY' (reading) | 'DRAWING' | 'FITNESS'
  static Future<void> grant(BuildContext context, String activityType) async {
    final repo = context.read<BondingRepository>();
    Map<String, dynamic> res;
    try {
      res = await repo.completeActivity(activityType);
    } catch (_) {
      return; // never block the activity flow on a reward failure
    }
    if (res.isEmpty || !context.mounted) return;

    final stars = (res['stars_awarded'] ?? 0) as int;
    final gems = (res['gems_awarded'] ?? 0) as int;
    final allThree = (res['all_three_bonus'] ?? false) as bool;
    if (stars == 0 && gems == 0) return; // no reward this time — stay quiet

    final parts = <String>[];
    if (stars > 0) parts.add('+$stars ⭐');
    if (gems > 0) parts.add('+$gems 💎');
    var msg = parts.join('   ');
    if (allThree) msg += '   🎉 All 3 done — bonus gem!';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.deepPurple,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
