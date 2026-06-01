// /vault — child-facing Family Bond hub.
//
// Pink-gradient hero with the active vault progress as the headline.
// Sections: stars/gems pill row · Shop CTA · vault tracker · surprise gifts
// (animated cards) · kudos inbox preview · active adventures · streaks.
// Age-adaptive via AgeAdaptiveWidgetFactory for the vault visual itself.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bonding_repository.dart';
import '../models/bonding_models.dart';
import '../widgets/age_adaptive_factory.dart';
import '../widgets/bond_design.dart';
import '../widgets/mood_checkin_card.dart';
import '../widgets/streak_warning_banner.dart';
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
    final tasks = repo.customTasks.where((t) => t.active).toList();
    final streaks = repo.streaks;

    final vaultPct = vault == null || vault.targetBondTokens == 0
        ? 0.0
        : (vault.currentBondTokens / vault.targetBondTokens).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: BondPalette.bg,
      body: RefreshIndicator(
        color: BondPalette.pink,
        onRefresh: repo.refreshAll,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: BondHero(
                gradient: BondPalette.pinkGradient,
                title: 'Family Bond',
                subtitle: vault == null
                    ? 'Your bond meter starts here'
                    : '${vault.currentBondTokens} of ${vault.targetBondTokens} BondTokens',
                emoji: '💖',
                trailing: _CircleIconBtn(
                  icon: Icons.refresh_rounded,
                  onTap: repo.refreshAll,
                ),
                height: 230,
                bottom: vault == null
                    ? null
                    : _VaultHeroBar(progress: vaultPct, reward: vault.realWorldReward),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
            // Loss-aversion banner — shows when any streak is in the
            // 36-47h "about to break" window.
            SliverToBoxAdapter(
              child: StreakWarningBanner(pairingId: repo.pairingId ?? ''),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Mood checkin
                  MoodCheckinCard(childId: repo.pairingId ?? ''),
                  const SizedBox(height: 14),
                  // Stars + Gems pill row
                  Row(children: [
                    Expanded(child: _CurrencyCard(
                      emoji: '⭐', label: 'Stars', value: repo.stars,
                      color: BondPalette.starGold,
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: _CurrencyCard(
                      emoji: '💎', label: 'Gems', value: repo.gems,
                      color: BondPalette.gemBlue,
                    )),
                  ]),
                  const SizedBox(height: 14),
                  // Shop CTA
                  _ShopCta(onTap: () {
                    Navigator.of(context)
                        .push(MaterialPageRoute<void>(
                          builder: (_) => const ShopScreen(),
                        ))
                        .then((_) => context.read<BondingRepository>().refreshAll());
                  }),
                  const SizedBox(height: 18),
                  // Vault tracker (age-adaptive widget kept)
                  if (vault != null)
                    BondCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SectionLabel('🏆 Family Vault'),
                          const SizedBox(height: 10),
                          factory.buildVaultTracker(
                            current: vault.currentBondTokens,
                            target: vault.targetBondTokens,
                            description: vault.description,
                            reward: vault.realWorldReward,
                          ),
                        ],
                      ),
                    ),
                  // Surprise gifts
                  if (gifts.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    _SectionLabel('🎁 Surprises for you'),
                    const SizedBox(height: 8),
                    ...gifts.map((g) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _SurpriseTile(
                            gift: g,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => SurpriseGiftRevealScreen(gift: g),
                              ),
                            ),
                          ),
                        )),
                  ],
                  // Kudos
                  const SizedBox(height: 18),
                  _SectionHeader(
                    label: '💜 Kindness Inbox',
                    actionLabel: repo.kudosUnread > 0
                        ? 'See all (${repo.kudosUnread} new)'
                        : 'See all',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const KudosInboxScreen()),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (kudos.isEmpty)
                    BondCard(
                      child: Text(
                        'Nothing yet — your grown-up will send something soon!',
                        style: BondText.body(),
                      ),
                    )
                  else
                    BondCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (var i = 0; i < kudos.take(3).length; i++) ...[
                            _KudosTile(
                              k: kudos[i],
                              onTap: () {
                                if (kudos[i].seenAt == null) {
                                  repo.markKudosSeen(kudos[i].id);
                                }
                              },
                            ),
                            if (i < kudos.take(3).length - 1)
                              const Divider(height: 1, color: BondPalette.divider, indent: 16, endIndent: 16),
                          ],
                        ],
                      ),
                    ),
                  // Adventures
                  const SizedBox(height: 18),
                  _SectionHeader(
                    label: '🧭 Adventures',
                    actionLabel: repo.pairingId != null ? 'Log' : null,
                    onAction: repo.pairingId != null
                        ? () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => AdventureLogScreen(pairingId: repo.pairingId!),
                              ),
                            )
                        : null,
                  ),
                  const SizedBox(height: 8),
                  if (adventures.isEmpty)
                    BondCard(child: Text('No adventures right now.', style: BondText.body()))
                  else
                    Column(
                      children: adventures
                          .map((a) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _AdventureTile(
                                  a: a,
                                  onDone: () => repo.markAdventureChildDone(a.id),
                                ),
                              ))
                          .toList(),
                    ),
                  // Custom tasks from parent
                  if (tasks.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    _SectionLabel('🧹 Tasks from your grown-up'),
                    const SizedBox(height: 8),
                    ...tasks.map((t) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _CustomTaskTile(
                            task: t,
                            onClaim: () async {
                              final stars = await repo.claimCustomTask(t.id);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(stars > 0
                                      ? 'Got it! +$stars ⭐'
                                      : 'Already done — come back later!'),
                                  backgroundColor: stars > 0
                                      ? BondPalette.starGold
                                      : BondPalette.textMuted,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(14)),
                                ),
                              );
                            },
                          ),
                        )),
                  ],
                  // Streaks
                  if (streaks.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    _SectionLabel('🔥 Streaks'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: streaks.map(_streakPill).toList(),
                    ),
                  ],
                  const SizedBox(height: 40),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _streakPill(FamilyStreak s) {
    final tier = _streakTier(s.currentCount);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
      decoration: BoxDecoration(
        color: tier.color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tier.color.withOpacity(0.45)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(tier.emoji, style: const TextStyle(fontSize: 14)),
        const SizedBox(width: 6),
        Text(
          '${_streakLabel(s.streakType)} ×${s.currentCount}',
          style: BondText.label(size: 12, color: tier.color),
        ),
      ]),
    );
  }

  _StreakTier _streakTier(int count) {
    if (count >= 30) return _StreakTier('💎', BondPalette.purpleDark);
    if (count >= 14) return _StreakTier('🥇', const Color(0xFFCFA02C));
    if (count >= 7)  return _StreakTier('🥈', const Color(0xFF8E96A6));
    if (count >= 3)  return _StreakTier('🥉', const Color(0xFFB47340));
    return _StreakTier('✨', BondPalette.amber);
  }

  String _streakLabel(String type) {
    switch (type) {
      case 'SYNC_DAY':       return 'Sync';
      case 'KINDNESS_ACT':   return 'Kindness';
      case 'CO_ADVENTURE_WIN': return 'Quest';
      default:               return type;
    }
  }
}

class _StreakTier {
  const _StreakTier(this.emoji, this.color);
  final String emoji;
  final Color color;
}

// ── Hero vault progress bar ──────────────────────────────────────────────────

class _VaultHeroBar extends StatelessWidget {
  const _VaultHeroBar({required this.progress, required this.reward});
  final double progress;
  final String reward;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (reward.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              const Text('🎯', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(reward,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: BondText.body(size: 12,
                        color: Colors.white.withOpacity(0.95))),
              ),
            ]),
          ),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progress),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => LinearProgressIndicator(
              value: v,
              minHeight: 10,
              backgroundColor: Colors.white.withOpacity(0.22),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _CircleIconBtn extends StatelessWidget {
  const _CircleIconBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withOpacity(0.20),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) =>
      Text(label, style: BondText.title(size: 16));
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, this.actionLabel, this.onAction});
  final String label;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _SectionLabel(label),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: BondPalette.pink),
              child: Text(actionLabel!,
                  style: BondText.label(size: 12, color: BondPalette.pink)),
            ),
        ],
      );
}

class _CurrencyCard extends StatelessWidget {
  const _CurrencyCard({
    required this.emoji,
    required this.label,
    required this.value,
    required this.color,
  });
  final String emoji;
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.22), color.withOpacity(0.10)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 30)),
          const SizedBox(height: 4),
          Text('$value',
              style: BondText.hero(
                  size: 24, color: BondPalette.textPrimary)),
          Text(label,
              style: BondText.label(
                  size: 11, color: BondPalette.textSecondary)),
        ],
      ),
    );
  }
}

class _ShopCta extends StatelessWidget {
  const _ShopCta({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: BondPalette.tealGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: BondPalette.teal.withOpacity(0.30),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Open Shop', style: BondText.hero(size: 18)),
                    const SizedBox(height: 2),
                    Text('Spend your stars & gems!',
                        style: BondText.body(
                            size: 12, color: Colors.white.withOpacity(0.85))),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _SurpriseTile extends StatelessWidget {
  const _SurpriseTile({required this.gift, required this.onTap});
  final SurpriseGift gift;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFF5CF), Color(0xFFFFE5B4)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFB84D).withOpacity(0.5)),
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: BondPalette.amberGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.card_giftcard_rounded,
                    color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('A surprise — ${gift.stars} ⭐',
                        style: BondText.title(size: 15)),
                    Text('Tap to open it!',
                        style: BondText.body(size: 12)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: BondPalette.amberDark),
            ],
          ),
        ),
      ),
    );
  }
}

class _KudosTile extends StatelessWidget {
  const _KudosTile({required this.k, required this.onTap});
  final Kudos k;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _iconColor(k).withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(_icon(k), color: _iconColor(k), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                k.message ?? _title(k),
                style: BondText.body(
                  size: 13,
                  color: BondPalette.textPrimary,
                ).copyWith(
                  fontWeight: k.seenAt == null ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (k.seenAt == null)
              Container(
                width: 8, height: 8,
                decoration: const BoxDecoration(
                  color: BondPalette.pink,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _icon(Kudos k) {
    switch (k.type) {
      case 'STICKER':    return Icons.emoji_emotions_rounded;
      case 'VOICE_NOTE': return Icons.mic_rounded;
      default:           return Icons.celebration_rounded;
    }
  }

  Color _iconColor(Kudos k) {
    switch (k.type) {
      case 'STICKER':    return BondPalette.amber;
      case 'VOICE_NOTE': return BondPalette.purple;
      default:           return BondPalette.pink;
    }
  }

  String _title(Kudos k) {
    switch (k.type) {
      case 'STICKER':    return 'A sticker from your grown-up';
      case 'VOICE_NOTE': return 'Voice note from your grown-up';
      default:           return 'Kindness';
    }
  }
}

class _AdventureTile extends StatelessWidget {
  const _AdventureTile({required this.a, required this.onDone});
  final CoAdventure a;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return BondCard(
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: BondPalette.purpleGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.flag_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.title, style: BondText.title(size: 14)),
                const SizedBox(height: 2),
                Text(
                  a.description.isEmpty
                      ? '+${a.rewardStars} ⭐ reward'
                      : a.description,
                  style: BondText.body(size: 12),
                ),
              ],
            ),
          ),
          if (a.status == 'PENDING')
            ElevatedButton(
              onPressed: onDone,
              style: ElevatedButton.styleFrom(
                backgroundColor: BondPalette.purple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text('Done!', style: BondText.label(size: 12, color: Colors.white)),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: BondPalette.purple.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(a.status,
                  style: BondText.label(size: 10, color: BondPalette.purpleDark)),
            ),
        ],
      ),
    );
  }
}

// ── Custom task tile — parent-defined chore the kid claims for Stars ────────

class _CustomTaskTile extends StatelessWidget {
  const _CustomTaskTile({required this.task, required this.onClaim});
  final CustomTaskItem task;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final canClaim = task.canClaimNow;
    final cooldownLabel = switch (task.frequency) {
      'WEEKLY'   => 'Once a week',
      'ONE_TIME' => 'One time only',
      _          => 'Once a day',
    };
    return BondCard(
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: BondPalette.tealGradient,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(task.emoji, style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(task.name, style: BondText.title(size: 14)),
                const SizedBox(height: 2),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: BondPalette.teal.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(cooldownLabel,
                        style: BondText.label(
                            size: 10, color: BondPalette.tealDark)),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: BondPalette.starGold.withOpacity(0.55)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Text('⭐', style: TextStyle(fontSize: 10)),
                      const SizedBox(width: 2),
                      Text('+${task.rewardStars}',
                          style: BondText.label(
                              size: 11, color: BondPalette.textPrimary)),
                    ]),
                  ),
                ]),
              ],
            ),
          ),
          if (canClaim)
            GestureDetector(
              onTap: onClaim,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: BondPalette.tealGradient,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: BondPalette.teal.withOpacity(0.30),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: const [
                  Icon(Icons.check_rounded, color: Colors.white, size: 16),
                  SizedBox(width: 4),
                  Text('Done!',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ]),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: BondPalette.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: BondPalette.divider),
              ),
              child: Text(
                task.frequency == 'ONE_TIME' ? 'Done ✓' : 'Done today ✓',
                style: BondText.label(
                    size: 11, color: BondPalette.textMuted),
              ),
            ),
        ],
      ),
    );
  }
}
