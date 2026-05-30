// /vault — child-facing Family Bond hub.
//
// Surfaces everything the BondingRepository loads for the child: the vault
// progress tracker, pending surprise gifts (tap to reveal), received kudos,
// active co-adventures, and family streaks. Age-adaptive via
// AgeAdaptiveWidgetFactory.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bonding_repository.dart';
import '../models/bonding_models.dart';
import '../widgets/age_adaptive_factory.dart';
import '../widgets/mood_checkin_card.dart';
import 'adventure_log_screen.dart';
import 'kudos_inbox_screen.dart';
import 'shop_screen.dart';
import 'surprise_gift_reveal_screen.dart';

class FamilyVaultScreen extends StatefulWidget {
  const FamilyVaultScreen({super.key});

  @override
  State<FamilyVaultScreen> createState() => _FamilyVaultScreenState();
}

class _FamilyVaultScreenState extends State<FamilyVaultScreen> {
  @override
  void initState() {
    super.initState();
    // Pull the latest pairing data whenever the child opens this screen, so a
    // vault/kudos/gift the parent created after app launch shows up without
    // needing a manual pull-to-refresh.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BondingRepository>().refreshAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<BondingRepository>();
    final factory = AgeAdaptiveWidgetFactory(repo.ageGroup);
    final vault = repo.vault;
    final gifts = repo.pendingGifts;
    final kudos = repo.kudos.where((k) => k.safetyStatus == 'APPROVED').toList();
    final adventures = repo.activeAdventures;
    final streaks = repo.streaks;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family Bond'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: repo.refreshAll,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: repo.refreshAll,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Daily mood check-in ──────────────────────────────────────
            MoodCheckinCard(childId: repo.pairingId ?? ''),
            const SizedBox(height: 8),

            // ── My score (Stars / Gems) ──────────────────────────────────
            Row(
              children: [
                Expanded(child: _scoreCard('⭐', 'Stars', repo.stars, const Color(0xFFFFF3D6))),
                const SizedBox(width: 12),
                Expanded(child: _scoreCard('💎', 'Gems', repo.gems, const Color(0xFFE3F0FF))),
              ],
            ),
            const SizedBox(height: 12),
            // ── Shop entry ───────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.storefront),
                label: const Text('Open Shop — spend your Stars & Gems'),
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const ShopScreen()))
                    .then((_) => context.read<BondingRepository>().refreshAll()),
              ),
            ),
            const SizedBox(height: 16),

            // ── Vault tracker ────────────────────────────────────────────
            if (vault == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: Text('No active vault yet.')),
              )
            else
              factory.buildVaultTracker(
                current: vault.currentBondTokens,
                target: vault.targetBondTokens,
                description: vault.description,
                reward: vault.realWorldReward,
              ),

            // ── Surprise gifts (pending) ─────────────────────────────────
            if (gifts.isNotEmpty) ...[
              const SizedBox(height: 20),
              _sectionTitle('🎁 Surprises for you'),
              const SizedBox(height: 6),
              ...gifts.map((g) => Card(
                    color: const Color(0xFFFFF3D6),
                    child: ListTile(
                      leading: const Icon(Icons.card_giftcard, color: Colors.deepOrange, size: 32),
                      title: Text('A surprise — ${g.stars} ⭐'),
                      subtitle: const Text('Tap to open it!'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SurpriseGiftRevealScreen(gift: g),
                        ),
                      ),
                    ),
                  )),
            ],

            // ── Kudos ────────────────────────────────────────────────────
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _sectionTitle('💜 Kindness Inbox'),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const KudosInboxScreen()),
                  ),
                  child: Text(repo.kudosUnread > 0 ? 'See all (${repo.kudosUnread} new)' : 'See all'),
                ),
              ],
            ),
            if (kudos.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Nothing yet — your grown-up will send something soon!'),
              )
            else
              ...kudos.take(3).map((k) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: _kudosIcon(k),
                    title: Text(k.message ?? _kudosTitle(k)),
                    trailing: k.seenAt == null
                        ? const Icon(Icons.fiber_manual_record, color: Colors.deepPurple, size: 12)
                        : null,
                    onTap: () {
                      if (k.seenAt == null) repo.markKudosSeen(k.id);
                    },
                  )),

            // ── Active adventures ────────────────────────────────────────
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _sectionTitle('🧭 Adventures'),
                if (repo.pairingId != null)
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AdventureLogScreen(pairingId: repo.pairingId!),
                      ),
                    ),
                    child: const Text('Log'),
                  ),
              ],
            ),
            if (adventures.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No adventures right now.'),
              )
            else
              ...adventures.map((a) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.flag, color: Colors.blueAccent),
                      title: Text(a.title),
                      subtitle: Text(a.description.isEmpty ? '${a.rewardStars} ⭐ reward' : a.description),
                      trailing: a.status == 'PENDING'
                          ? ElevatedButton(
                              onPressed: () => repo.markAdventureChildDone(a.id),
                              child: const Text('Done!'),
                            )
                          : Text(a.status, style: const TextStyle(fontSize: 11, color: Colors.black54)),
                    ),
                  )),

            // ── Streaks ──────────────────────────────────────────────────
            if (streaks.isNotEmpty) ...[
              const SizedBox(height: 20),
              _sectionTitle('🔥 Streaks'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: streaks.map(_streakPill).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String t) =>
      Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16));

  Widget _scoreCard(String emoji, String label, int value, Color bg) => Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(height: 4),
            Text('$value',
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87)),
            Text(label, style: const TextStyle(fontSize: 13, color: Colors.black54)),
          ],
        ),
      );

  Widget _streakPill(FamilyStreak s) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFF3EEFF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFD8C9FF)),
        ),
        child: Text(
          '${_streakLabel(s.streakType)} ×${s.currentCount}',
          style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600, color: Colors.deepPurple),
        ),
      );

  Widget _kudosIcon(Kudos k) {
    switch (k.type) {
      case 'STICKER':
        return const Icon(Icons.emoji_emotions, color: Colors.amber, size: 30);
      case 'VOICE_NOTE':
        return const Icon(Icons.mic, color: Colors.deepPurple, size: 30);
      default:
        return const Icon(Icons.celebration, color: Colors.pink, size: 30);
    }
  }

  String _kudosTitle(Kudos k) {
    switch (k.type) {
      case 'STICKER':
        return 'A sticker from your grown-up';
      case 'VOICE_NOTE':
        return 'Voice note from your grown-up';
      default:
        return 'Kindness';
    }
  }

  String _streakLabel(String type) {
    switch (type) {
      case 'SYNC_DAY':
        return 'Sync';
      case 'KINDNESS_ACT':
        return 'Kindness';
      case 'CO_ADVENTURE_WIN':
        return 'Quest';
      default:
        return type;
    }
  }
}
