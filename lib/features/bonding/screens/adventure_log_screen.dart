// /adventure-log — kid's history of co-adventures.
//
// Purple-gradient hero, status-coded cards, emoji-rich tiles.

import 'package:flutter/material.dart';

import '../data/bonding_api.dart';
import '../models/bonding_models.dart';
import '../widgets/bond_design.dart';

class AdventureLogScreen extends StatefulWidget {
  const AdventureLogScreen({super.key, required this.pairingId});
  final String pairingId;

  @override
  State<AdventureLogScreen> createState() => _AdventureLogScreenState();
}

class _AdventureLogScreenState extends State<AdventureLogScreen> {
  final _api = BondingApi();
  List<CoAdventure> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final r = await _api.adventureLog(widget.pairingId);
    if (!mounted) return;
    setState(() {
      _items = r;
      _loading = false;
    });
  }

  int get _verified =>
      _items.where((a) => a.status == 'VERIFIED').length;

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
                title: 'Adventure Log',
                subtitle: _loading
                    ? 'Loading…'
                    : (_items.isEmpty
                        ? 'No adventures yet'
                        : '$_verified verified · ${_items.length} total'),
                emoji: '🧭',
                height: 200,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 18)),
            if (_loading)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, __) => const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: BondCard(
                        child: BondSkeleton(width: double.infinity, height: 40),
                      ),
                    ),
                    childCount: 4,
                  ),
                ),
              )
            else if (_items.isEmpty)
              const SliverFillRemaining(
                child: BondEmptyState(
                  emoji: '🗺️',
                  title: 'No adventures yet',
                  hint:
                      'Adventures appear here once you and your grown-up start one together.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _AdventureLogTile(a: _items[i]),
                    ),
                    childCount: _items.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AdventureLogTile extends StatelessWidget {
  const _AdventureLogTile({required this.a});
  final CoAdventure a;

  @override
  Widget build(BuildContext context) {
    final s = _StatusInfo.from(a.status);
    return BondCard(
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  s.color.withOpacity(0.25),
                  s.color.withOpacity(0.10),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(s.emoji, style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BondText.title(size: 14)),
                if (a.description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(a.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: BondText.body(size: 12)),
                ],
                const SizedBox(height: 6),
                Row(children: [
                  if (a.rewardStars > 0) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: BondPalette.starGold.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('+${a.rewardStars}⭐',
                          style: BondText.label(
                              size: 11,
                              color: BondPalette.starGold)),
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (a.rewardGems > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: BondPalette.gemBlue.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('+${a.rewardGems}💎',
                          style: BondText.label(
                              size: 11, color: BondPalette.gemBlue)),
                    ),
                ]),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: s.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(s.label,
                style: BondText.label(size: 10, color: s.color)),
          ),
        ],
      ),
    );
  }
}

class _StatusInfo {
  const _StatusInfo(this.emoji, this.label, this.color);
  final String emoji;
  final String label;
  final Color color;

  factory _StatusInfo.from(String status) {
    switch (status) {
      case 'VERIFIED':
        return _StatusInfo('🏆', 'Done', const Color(0xFF1E7A45));
      case 'CHILD_DONE':
        return _StatusInfo('⏳', 'Waiting', BondPalette.amber);
      case 'EXPIRED':
        return _StatusInfo('⌛', 'Expired', BondPalette.textMuted);
      default:
        return _StatusInfo('🎯', 'Active', BondPalette.purple);
    }
  }
}
