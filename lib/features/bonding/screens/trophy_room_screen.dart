// /trophies — the kid's badge gallery.
//
// Reads from GET /v2/gamification/achievements/<pairing_id>. Locked badges
// render greyscale with the lock icon; unlocked badges show the emoji in
// full colour with a "since <date>" caption.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bonding_api.dart';
import '../data/bonding_repository.dart';
import '../models/bonding_models.dart';

class TrophyRoomScreen extends StatefulWidget {
  const TrophyRoomScreen({super.key});

  @override
  State<TrophyRoomScreen> createState() => _TrophyRoomScreenState();
}

class _TrophyRoomScreenState extends State<TrophyRoomScreen> {
  final _api = BondingApi();
  bool _loading = true;
  List<AchievementBadge> _badges = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final pairingId = context.read<BondingRepository>().pairingId;
    if (pairingId == null) {
      setState(() => _loading = false);
      return;
    }
    final list = await _api.achievements(pairingId);
    if (!mounted) return;
    setState(() {
      _badges = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = _badges.where((b) => b.unlocked).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trophy Room'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text(
                    '$unlocked / ${_badges.length} badges earned',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _badges.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                    itemBuilder: (_, i) => _BadgeTile(badge: _badges[i]),
                  ),
                ),
              ],
            ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge});
  final AchievementBadge badge;

  @override
  Widget build(BuildContext context) {
    final unlocked = badge.unlocked;
    return Card(
      elevation: unlocked ? 4 : 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: unlocked ? null : Colors.grey.shade100,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Opacity(
              opacity: unlocked ? 1.0 : 0.30,
              child: Text(
                badge.emoji,
                style: const TextStyle(fontSize: 48),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              badge.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: unlocked ? null : Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              badge.description,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade700,
              ),
            ),
            if (!unlocked)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child:
                    Icon(Icons.lock_outline, size: 14, color: Colors.grey.shade500),
              ),
          ],
        ),
      ),
    );
  }
}
