// Compact, self-loading level badge: emoji + level number + tiny progress
// bar to the next level. Drop it anywhere; it fetches its own data from
// /v2/gamification/level/<pairing_id> on first build.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bonding_api.dart';
import '../data/bonding_repository.dart';
import '../models/bonding_models.dart';
import '../screens/trophy_room_screen.dart';
import 'celebration_overlay.dart';

class LevelBadge extends StatefulWidget {
  const LevelBadge({super.key, this.compact = true});

  /// Compact = 56×56 floating chip. Full = wider card with title + progress.
  final bool compact;

  @override
  State<LevelBadge> createState() => _LevelBadgeState();
}

class _LevelBadgeState extends State<LevelBadge> {
  final _api = BondingApi();
  ChildLevelInfo _info = ChildLevelInfo.empty();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final pairingId = context.read<BondingRepository>().pairingId;
    if (pairingId == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final info = await _api.level(pairingId);
    if (!mounted) return;
    // Level-up detection: if the kid just jumped to a new level (not the
    // initial empty → first load), fire the celebration overlay.
    final wasReal = !_loading && _info.lifetimeStars > 0;
    final leveledUp = wasReal && info.level > _info.level;
    setState(() {
      _info = info;
      _loading = false;
    });
    if (leveledUp) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          showCelebration(
            context,
            emoji: info.emoji,
            title: 'Level up!',
            subtitle: "You're now Lv ${info.level} — ${info.title}!",
          );
        }
      });
    }
  }

  void _open() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const TrophyRoomScreen()),
    ).then((_) => _load());  // refresh in case new badges unlocked while away
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return SizedBox(
        width: widget.compact ? 56 : 180,
        height: widget.compact ? 56 : 64,
        child: const Center(
          child: SizedBox(
              width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      );
    }
    return widget.compact ? _compact() : _full();
  }

  Widget _compact() {
    return GestureDetector(
      onTap: _open,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6D28D9).withOpacity(0.45),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_info.emoji, style: const TextStyle(fontSize: 22)),
            Text(
              'Lv ${_info.level}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _full() {
    final totalRange =
        _info.starsIntoLevel + _info.starsToNextLevel;
    final progress = totalRange == 0 ? 1.0 : (_info.starsIntoLevel / totalRange);
    return GestureDetector(
      onTap: _open,
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Text(_info.emoji, style: const TextStyle(fontSize: 36)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Level ${_info.level} — ${_info.title}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: Colors.grey.shade200,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _info.starsToNextLevel > 0
                          ? '${_info.starsToNextLevel}⭐ to next level'
                          : 'Top tier!',
                      style:
                          TextStyle(fontSize: 11, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
