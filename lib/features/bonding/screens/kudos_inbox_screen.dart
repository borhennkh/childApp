// /kudos — kid's kindness inbox. Pink-gradient hero, sticker-tile cards
// with reveal animation, unread dot indicator.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bonding_repository.dart';
import '../models/bonding_models.dart';
import '../widgets/bond_design.dart';

class KudosInboxScreen extends StatefulWidget {
  const KudosInboxScreen({super.key});

  @override
  State<KudosInboxScreen> createState() => _KudosInboxScreenState();
}

class _KudosInboxScreenState extends State<KudosInboxScreen> {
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
    final items =
        repo.kudos.where((k) => k.safetyStatus == 'APPROVED').toList();
    final unread = items.where((k) => k.seenAt == null).length;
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
                title: 'Kindness Inbox',
                subtitle: items.isEmpty
                    ? 'Nothing yet'
                    : unread > 0
                        ? '$unread new message${unread == 1 ? '' : 's'} for you'
                        : '${items.length} total',
                emoji: '💌',
                height: 200,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 18)),
            if (items.isEmpty)
              const SliverFillRemaining(
                child: BondEmptyState(
                  emoji: '💕',
                  title: 'Nothing yet',
                  hint:
                      'Your grown-up will send you stickers and notes here — '
                      'pull down to check!',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _KudosCard(
                        k: items[i],
                        onTap: () async {
                          if (items[i].seenAt == null) {
                            await repo.markKudosSeen(items[i].id);
                          }
                        },
                      ),
                    ),
                    childCount: items.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _KudosCard extends StatelessWidget {
  const _KudosCard({required this.k, required this.onTap});
  final Kudos k;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = k.seenAt == null;
    final color = _colorFor(k);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: unread
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      color.withOpacity(0.16),
                      color.withOpacity(0.04),
                    ],
                  )
                : const LinearGradient(colors: [Colors.white, Colors.white]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: unread ? color.withOpacity(0.45) : BondPalette.divider,
              width: unread ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(unread ? 0.18 : 0.06),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52, height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.30),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(_emojiFor(k),
                    style: const TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(k.message ?? _titleFor(k),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: BondText.title(size: 14).copyWith(
                            fontWeight: unread
                                ? FontWeight.w800
                                : FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(_relative(k.sentAt),
                        style: BondText.body(size: 11)),
                  ],
                ),
              ),
              if (unread)
                Container(
                  width: 10, height: 10,
                  decoration: BoxDecoration(
                    color: BondPalette.pink,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: BondPalette.pink.withOpacity(0.5),
                        blurRadius: 8,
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

  String _emojiFor(Kudos k) {
    if (k.message != null && k.message!.isNotEmpty) return '💌';
    switch (k.type) {
      case 'STICKER':    return '⭐';
      case 'VOICE_NOTE': return '🎙️';
      default:           return '🎉';
    }
  }

  Color _colorFor(Kudos k) {
    switch (k.type) {
      case 'STICKER':    return BondPalette.amber;
      case 'VOICE_NOTE': return BondPalette.purple;
      default:           return BondPalette.pink;
    }
  }

  String _titleFor(Kudos k) {
    switch (k.type) {
      case 'STICKER':    return 'A sticker from your grown-up';
      case 'VOICE_NOTE': return 'Voice note from your grown-up';
      default:           return 'Kindness ✨';
    }
  }

  String _relative(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'just now';
    if (d.inHours < 1)   return '${d.inMinutes} min ago';
    if (d.inDays < 1)    return '${d.inHours} h ago';
    return '${d.inDays} d ago';
  }
}
