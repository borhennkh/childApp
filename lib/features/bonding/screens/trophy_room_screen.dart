// /trophies — the kid's badge gallery.
//
// Purple gradient hero with "N / total badges" + animated progress ring.
// Grid of badges: locked = greyscale + lock icon, unlocked = glow + animated
// reveal. Tapping a badge opens a detail bottom-sheet with unlock date and
// hint. Skeleton loaders for fast perceived load.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/bonding_api.dart';
import '../data/bonding_repository.dart';
import '../models/bonding_models.dart';
import '../widgets/bond_design.dart';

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

  int get _unlocked => _badges.where((b) => b.unlocked).length;
  int get _total => _badges.length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BondPalette.bg,
      body: RefreshIndicator(
        color: BondPalette.purple,
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: BondHero(
                gradient: BondPalette.purpleGradient,
                title: 'Trophy Room',
                subtitle: _loading
                    ? 'Loading…'
                    : '$_unlocked of $_total trophies earned',
                emoji: '🏆',
                trailing: _CircleIconBtn(
                  icon: Icons.refresh_rounded,
                  onTap: _load,
                ),
                height: 220,
                bottom: _HeroProgress(unlocked: _unlocked, total: _total),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
            if (_loading)
              const SliverToBoxAdapter(child: _LoadingGrid())
            else if (_badges.isEmpty)
              const SliverFillRemaining(
                child: BondEmptyState(
                  emoji: '🏅',
                  title: 'No trophies yet',
                  hint: 'Do quests, build streaks, and adventure with your parent to earn trophies!',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _BadgeTile(
                      badge: _badges[i],
                      onTap: () => _openDetail(_badges[i]),
                    ),
                    childCount: _badges.length,
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  void _openDetail(AchievementBadge badge) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _BadgeDetailSheet(badge: badge),
    );
  }
}

// ── Hero progress ring ──────────────────────────────────────────────────────

class _HeroProgress extends StatelessWidget {
  const _HeroProgress({required this.unlocked, required this.total});
  final int unlocked;
  final int total;

  @override
  Widget build(BuildContext context) {
    final t = total == 0 ? 0.0 : unlocked / total;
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
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
              Text('$unlocked',
                  style: BondText.hero(size: 18, color: Colors.white)),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            unlocked == total && total > 0
                ? 'Trophy collection complete!'
                : 'Keep earning to fill the shelf!',
            style: BondText.body(
                size: 13, color: Colors.white.withOpacity(0.95)),
          ),
        ),
      ],
    );
  }
}

// ── Badge tile (grid item) ───────────────────────────────────────────────────

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge, required this.onTap});
  final AchievementBadge badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unlocked = badge.unlocked;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        decoration: BoxDecoration(
          gradient: unlocked
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white,
                    BondPalette.purple.withOpacity(0.08),
                  ],
                )
              : const LinearGradient(
                  colors: [Color(0xFFF3F1F8), Color(0xFFE9E6EF)],
                ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: unlocked
                ? BondPalette.purple.withOpacity(0.35)
                : Colors.transparent,
            width: 1.4,
          ),
          boxShadow: unlocked
              ? [
                  BoxShadow(
                    color: BondPalette.purple.withOpacity(0.20),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Container(
              width: 70,
              height: 70,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: unlocked ? Colors.white : Colors.transparent,
                shape: BoxShape.circle,
                boxShadow: unlocked
                    ? [
                        BoxShadow(
                          color: BondPalette.purple.withOpacity(0.18),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Opacity(
                opacity: unlocked ? 1.0 : 0.25,
                child: Text(badge.emoji,
                    style: const TextStyle(fontSize: 42)),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              badge.title,
              textAlign: TextAlign.center,
              style: BondText.title(
                size: 14,
                color: unlocked
                    ? BondPalette.textPrimary
                    : BondPalette.textMuted,
              ),
            ),
            const Spacer(),
            if (unlocked)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: BondPalette.purple.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('Earned',
                    style: BondText.label(
                        size: 10, color: BondPalette.purpleDark)),
              )
            else
              const Icon(Icons.lock_outline_rounded,
                  size: 16, color: BondPalette.textMuted),
          ],
        ),
      ),
    );
  }
}

// ── Detail bottom sheet ──────────────────────────────────────────────────────

class _BadgeDetailSheet extends StatelessWidget {
  const _BadgeDetailSheet({required this.badge});
  final AchievementBadge badge;

  @override
  Widget build(BuildContext context) {
    final unlocked = badge.unlocked;
    final unlockedAt = badge.unlockedAt;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: BondPalette.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 22),
            Container(
              width: 110,
              height: 110,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: unlocked
                    ? BondPalette.purpleGradient
                    : const LinearGradient(
                        colors: [Color(0xFFE9E6EF), Color(0xFFD8D3E4)],
                      ),
                shape: BoxShape.circle,
                boxShadow: unlocked
                    ? [
                        BoxShadow(
                          color: BondPalette.purple.withOpacity(0.40),
                          blurRadius: 30,
                          offset: const Offset(0, 12),
                        ),
                      ]
                    : null,
              ),
              child: Opacity(
                opacity: unlocked ? 1.0 : 0.4,
                child: Text(badge.emoji,
                    style: const TextStyle(fontSize: 62)),
              ),
            ),
            const SizedBox(height: 18),
            Text(badge.title,
                textAlign: TextAlign.center,
                style: BondText.title(size: 20)),
            const SizedBox(height: 8),
            Text(badge.description,
                textAlign: TextAlign.center,
                style: BondText.body(size: 13)),
            const SizedBox(height: 18),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: unlocked
                    ? const Color(0xFFE8F6EE)
                    : BondPalette.purple.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                unlocked
                    ? (unlockedAt != null
                        ? 'Earned ${_formatDate(unlockedAt)}'
                        : 'Earned!')
                    : 'Keep going — you\'ll unlock it soon!',
                style: BondText.label(
                  size: 12,
                  color: unlocked
                      ? const Color(0xFF1E7A45)
                      : BondPalette.purpleDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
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

class _LoadingGrid extends StatelessWidget {
  const _LoadingGrid();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 6,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.85,
        ),
        itemBuilder: (_, __) => BondCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: const [
              BondSkeleton(width: 70, height: 70, radius: 35),
              SizedBox(height: 12),
              BondSkeleton(width: 80, height: 14),
              Spacer(),
              BondSkeleton(width: 50, height: 10),
            ],
          ),
        ),
      ),
    );
  }
}
