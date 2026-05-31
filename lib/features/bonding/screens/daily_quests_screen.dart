// /quests — today's 3 missions for the kid.
//
// Hero header (amber gradient) shows "X / 3 done" with an animated progress
// ring. Quest cards: vibrant when active, glowing tick when completed,
// reward chips for stars/gems. Skeletons while loading, empty-state if the
// kid is between quest sets.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/bonding_api.dart';
import '../data/bonding_repository.dart';
import '../models/bonding_models.dart';
import '../widgets/bond_design.dart';
import '../widgets/celebration_overlay.dart';

class DailyQuestsScreen extends StatefulWidget {
  const DailyQuestsScreen({super.key});

  @override
  State<DailyQuestsScreen> createState() => _DailyQuestsScreenState();
}

class _DailyQuestsScreenState extends State<DailyQuestsScreen> {
  final _api = BondingApi();
  bool _loading = true;
  List<DailyQuest> _quests = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final pairingId = context.read<BondingRepository>().pairingId;
    if (pairingId == null) {
      setState(() {
        _error = 'Not signed in yet.';
        _loading = false;
      });
      return;
    }
    try {
      final qs = await _api.todaysQuests(pairingId);
      if (!mounted) return;
      // Compare to previous state — if a refresh shows the kid JUST finished
      // the last remaining quest of the day, fire a celebration overlay.
      final prevDone = _quests.where((q) => q.completed).length;
      final newDone = qs.where((q) => q.completed).length;
      final justCompletedAll =
          qs.isNotEmpty && newDone == qs.length && newDone > prevDone;
      setState(() {
        _quests = qs;
        _loading = false;
        _error = null;
      });
      if (justCompletedAll) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            showCelebration(
              context,
              emoji: '🎉',
              title: 'All quests done!',
              subtitle: "Amazing work today — come back tomorrow for new ones.",
            );
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load quests.';
        _loading = false;
      });
    }
  }

  int get _done => _quests.where((q) => q.completed).length;
  int get _total => _quests.length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BondPalette.bg,
      body: RefreshIndicator(
        color: BondPalette.amber,
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: BondHero(
                gradient: BondPalette.amberGradient,
                title: "Today's Quests",
                subtitle: _loading
                    ? 'Loading…'
                    : (_total == 0
                        ? 'Come back later!'
                        : (_done == _total
                            ? 'All done! Amazing 🎉'
                            : '$_done / $_total finished')),
                emoji: '✅',
                trailing: _CircleIconBtn(
                  icon: Icons.refresh_rounded,
                  onTap: _load,
                ),
                height: 220,
                bottom: _HeroProgress(done: _done, total: _total),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
            if (_loading)
              const SliverToBoxAdapter(child: _LoadingSkeletons())
            else if (_error != null)
              SliverFillRemaining(
                child: BondEmptyState(
                  emoji: '⚠️',
                  title: 'Could not load quests',
                  hint: _error!,
                  ctaLabel: 'Try again',
                  onCta: _load,
                ),
              )
            else if (_quests.isEmpty)
              const SliverFillRemaining(
                child: BondEmptyState(
                  emoji: '🌙',
                  title: 'No quests right now',
                  hint: "Pull down to refresh — new quests appear each day.",
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: _QuestCard(quest: _quests[i]),
                  ),
                  childCount: _quests.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}

// ── Hero progress ring + count ───────────────────────────────────────────────

class _HeroProgress extends StatelessWidget {
  const _HeroProgress({required this.done, required this.total});
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final t = total == 0 ? 0.0 : done / total;
    return Row(
      children: [
        SizedBox(
          width: 56,
          height: 56,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 56,
                height: 56,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: t),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => CircularProgressIndicator(
                    value: v.clamp(0.0, 1.0),
                    strokeWidth: 6,
                    backgroundColor: Colors.white.withOpacity(0.25),
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
              Text('$done',
                  style: BondText.hero(size: 18, color: Colors.white)),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                done >= total && total > 0
                    ? 'You did it all today!'
                    : total == 0
                        ? 'Come back tomorrow.'
                        : 'Keep going, you got this!',
                style: BondText.body(
                  size: 13,
                  color: Colors.white.withOpacity(0.95),
                ),
              ),
            ],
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
  Widget build(BuildContext context) {
    return Material(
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
}

// ── Quest card ───────────────────────────────────────────────────────────────

class _QuestCard extends StatelessWidget {
  const _QuestCard({required this.quest});
  final DailyQuest quest;

  @override
  Widget build(BuildContext context) {
    final done = quest.completed;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        gradient: done
            ? const LinearGradient(
                colors: [Color(0xFFE9F9EF), Color(0xFFE0F4E8)],
              )
            : const LinearGradient(
                colors: [Colors.white, Color(0xFFFFFBEE)],
              ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: done
              ? const Color(0xFF65C18C).withOpacity(0.45)
              : BondPalette.amber.withOpacity(0.25),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: (done ? const Color(0xFF65C18C) : BondPalette.amber)
                .withOpacity(0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _EmojiTile(
                  emoji: quest.emoji,
                  done: done,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        quest.title,
                        style: BondText.title(size: 17).copyWith(
                          decoration:
                              done ? TextDecoration.lineThrough : null,
                          decorationThickness: 2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(quest.description,
                          style: BondText.body(size: 12)),
                    ],
                  ),
                ),
                if (done)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF65C18C),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_rounded,
                            color: Colors.white, size: 14),
                        const SizedBox(width: 3),
                        Text('Done!',
                            style: BondText.label(
                                size: 11, color: Colors.white)),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: quest.progressFraction),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => LinearProgressIndicator(
                  value: v.clamp(0.0, 1.0),
                  minHeight: 10,
                  backgroundColor: BondPalette.amber.withOpacity(0.15),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    done ? const Color(0xFF65C18C) : BondPalette.amber,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${quest.progress} / ${quest.target}',
                  style: BondText.label(
                      size: 12, color: BondPalette.textSecondary),
                ),
                Row(children: [
                  if (quest.rewardStars > 0)
                    _RewardChip(
                      icon: '⭐',
                      value: '+${quest.rewardStars}',
                      color: BondPalette.starGold,
                      faded: done,
                    ),
                  if (quest.rewardGems > 0) ...[
                    const SizedBox(width: 6),
                    _RewardChip(
                      icon: '💎',
                      value: '+${quest.rewardGems}',
                      color: BondPalette.gemBlue,
                      faded: done,
                    ),
                  ],
                ]),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmojiTile extends StatelessWidget {
  const _EmojiTile({required this.emoji, required this.done});
  final String emoji;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: done
            ? LinearGradient(colors: [
                const Color(0xFF65C18C).withOpacity(0.20),
                const Color(0xFF65C18C).withOpacity(0.10),
              ])
            : LinearGradient(colors: [
                BondPalette.amber.withOpacity(0.25),
                BondPalette.amber.withOpacity(0.10),
              ]),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Opacity(
        opacity: done ? 0.55 : 1.0,
        child: Text(emoji, style: const TextStyle(fontSize: 30)),
      ),
    );
  }
}

class _RewardChip extends StatelessWidget {
  const _RewardChip({
    required this.icon,
    required this.value,
    required this.color,
    this.faded = false,
  });
  final String icon;
  final String value;
  final Color color;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: faded ? 0.45 : 1.0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.35)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(icon, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 3),
          Text(value,
              style: BondText.label(
                  size: 12, color: BondPalette.textPrimary)),
        ]),
      ),
    );
  }
}

// ── Loading skeletons ────────────────────────────────────────────────────────

class _LoadingSkeletons extends StatelessWidget {
  const _LoadingSkeletons();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(3, (_) => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: BondCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                BondSkeleton(width: 56, height: 56, radius: 16),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BondSkeleton(width: 140, height: 16),
                      SizedBox(height: 8),
                      BondSkeleton(width: 200, height: 12),
                    ],
                  ),
                ),
              ]),
              SizedBox(height: 14),
              BondSkeleton(width: double.infinity, height: 10, radius: 6),
            ],
          ),
        ),
      )),
    );
  }
}
