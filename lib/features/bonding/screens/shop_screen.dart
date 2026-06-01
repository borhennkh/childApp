// Kid Shop — spend Stars and Gems.
//
// Modern teal-gradient hero with wallet balance overlay. Three sections:
//   • Unlock apps with Stars (per-blocked-app card with time options)
//   • Prizes (parent-defined real-world rewards)
//   • My requests (status badges for in-flight redemptions)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/services/storage_service.dart';
import '../data/bonding_api.dart';
import '../data/bonding_repository.dart';
import '../widgets/bond_design.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final _api = BondingApi();
  final _storage = StorageService();

  String? _deviceId;
  int _stars = 0;
  int _gems = 0;
  List<Map<String, dynamic>> _blocked = const [];
  List<Map<String, dynamic>> _passes = const [];
  List<Map<String, dynamic>> _prizes = const [];
  List<Map<String, dynamic>> _redemptions = const [];
  // HYBRID model — per-app approval mode. Resolved order: per-package row,
  // pairing-wide default row, then DEFAULT_MODE.
  Map<String, String> _policyByPackage = const {};
  String _defaultMode = 'AUTO';
  bool _loading = true;

  static const _timeOptions = [
    ('30 min', 30, 100),
    ('1 hour', 60, 200),
    ('2 hours', 120, 400),
  ];

  String get _pairingId => context.read<BondingRepository>().pairingId ?? '';

  /// Approval mode for a given package: per-package > pairing default > AUTO.
  String _modeFor(String packageName) =>
      _policyByPackage[packageName] ?? _defaultMode;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final pid = _pairingId;
    _deviceId = await _storage.getDeviceId();
    final wallet = pid.isEmpty
        ? <String, int>{'stars': 0, 'gems': 0}
        : await _api.wallet(pid);
    final blocked = (_deviceId == null)
        ? <Map<String, dynamic>>[]
        : await _api.blockedApps(_deviceId!);
    final prizes = pid.isEmpty ? <Map<String, dynamic>>[] : await _api.prizes(pid);
    final passes = pid.isEmpty ? <Map<String, dynamic>>[] : await _api.timePasses(pid);
    final reds = pid.isEmpty
        ? <Map<String, dynamic>>[]
        : await _api.redemptions(pid);
    // Policies — drive the "buy now" vs "ask permission" button labels.
    final policies =
        pid.isEmpty ? <Map<String, dynamic>>[] : await _api.timePassPolicies(pid);
    final pkgMap = <String, String>{};
    String def = 'AUTO';
    for (final p in policies) {
      final pkg = (p['package_name'] ?? '') as String;
      final mode = (p['mode'] ?? 'AUTO') as String;
      if (pkg.isEmpty) {
        def = mode;
      } else {
        pkgMap[pkg] = mode;
      }
    }
    if (!mounted) return;
    setState(() {
      _stars = wallet['stars'] ?? 0;
      _gems = wallet['gems'] ?? 0;
      _blocked = blocked;
      _prizes = prizes;
      _passes = passes;
      _redemptions = reds;
      _policyByPackage = pkgMap;
      _defaultMode = def;
      _loading = false;
    });
  }

  void _toast(String msg, {bool ok = true}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: ok ? BondPalette.teal : Colors.redAccent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ));
  }

  Map<String, dynamic>? _passFor(String pkg) {
    for (final p in _passes) {
      if (p['package_name'] == pkg) return p;
    }
    return null;
  }

  Future<void> _buyTime(Map<String, dynamic> app, int minutes, int cost) async {
    HapticFeedback.selectionClick();
    if (_stars < cost) {
      _toast('You need $cost ⭐ for that.', ok: false);
      return;
    }
    final res = await _api.requestTimePass(
      pairingId: _pairingId,
      deviceId: _deviceId ?? '',
      packageName: app['package_name'] as String,
      appName: (app['app_name'] ?? app['package_name']) as String,
      minutes: minutes,
    );
    if (res.containsKey('detail')) {
      _toast(res['detail'].toString(), ok: false);
    } else {
      // Backend resolves the policy server-side; the response's status tells
      // us whether the pass was instant-approved (AUTO) or pending (ASK).
      final status = (res['status'] ?? 'REQUESTED') as String;
      if (status == 'APPROVED') {
        _toast('Unlocked for $minutes min! 🚀');
      } else {
        _toast('Sent to your grown-up! 🎯');
      }
    }
    await _load();
  }

  Future<void> _redeem(Map<String, dynamic> prize, String currency) async {
    HapticFeedback.selectionClick();
    final cost = prize['gem_cost'] as int;
    if (currency == 'GEMS' && _gems < cost) {
      _toast('You need $cost 💎 for that.', ok: false);
      return;
    }
    if (currency == 'STARS' && _stars < cost * 1000) {
      _toast('You need ${cost * 1000} ⭐ for that.', ok: false);
      return;
    }
    final res = await _api.redeemPrize(
      pairingId: _pairingId,
      prizeId: prize['id'] as String,
      currency: currency,
    );
    if (res.containsKey('detail')) {
      _toast(res['detail'].toString(), ok: false);
    } else {
      _toast('Requested! Your grown-up will confirm it. 🎁');
    }
    await _load();
  }

  Future<void> _confirmReceived(String id) async {
    HapticFeedback.mediumImpact();
    await _api.confirmReceived(id);
    _toast('Awesome — enjoy! 🎉');
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BondPalette.bg,
      body: RefreshIndicator(
        color: BondPalette.teal,
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: BondHero(
                gradient: BondPalette.tealGradient,
                title: 'Shop',
                subtitle: 'Spend your Stars & Gems',
                emoji: '🛍️',
                trailing: _CircleIconBtn(
                  icon: Icons.refresh_rounded,
                  onTap: _load,
                ),
                height: 220,
                bottom: _walletStrip(),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            if (_loading)
              const SliverToBoxAdapter(child: _LoadingShop())
            else ...[
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    const _HowToEarnCard(),
                    const SizedBox(height: 22),
                    _SectionLabel('🔓 Unlock apps with Stars'),
                    const SizedBox(height: 8),
                    if (_blocked.isEmpty)
                      const BondCard(
                        child: Text(
                          "No locked apps right now. Ask your grown-up to block an app — then you can buy time with your Stars!",
                          style: TextStyle(
                              color: BondPalette.textSecondary, fontSize: 13),
                        ),
                      )
                    else
                      ..._blocked.map((app) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _BlockedCard(
                              app: app,
                              pass: _passFor(app['package_name'] as String),
                              mode: _modeFor(app['package_name'] as String),
                              onBuy: _buyTime,
                            ),
                          )),
                    const SizedBox(height: 22),
                    _SectionLabel('🎁 Prizes'),
                    const SizedBox(height: 8),
                    if (_prizes.isEmpty)
                      const BondCard(
                        child: Text(
                          "Your grown-up hasn't added prizes yet.",
                          style: TextStyle(
                              color: BondPalette.textSecondary, fontSize: 13),
                        ),
                      )
                    else
                      ..._prizes.map((p) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _PrizeCard(prize: p, onRedeem: _redeem),
                          )),
                    const SizedBox(height: 22),
                    _SectionLabel('📋 My requests'),
                    const SizedBox(height: 8),
                    if (_redemptions.isEmpty)
                      const BondCard(
                        child: Text(
                          'No prize requests yet.',
                          style: TextStyle(
                              color: BondPalette.textSecondary, fontSize: 13),
                        ),
                      )
                    else
                      ..._redemptions.map((r) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _RedemptionTile(
                              r: r,
                              onConfirm: _confirmReceived,
                            ),
                          )),
                    const SizedBox(height: 40),
                  ]),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _walletStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.22),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _walletItem('⭐', _stars, 'Stars'),
          Container(
            width: 1, height: 26,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            color: Colors.white.withOpacity(0.30),
          ),
          _walletItem('💎', _gems, 'Gems'),
        ],
      ),
    );
  }

  Widget _walletItem(String emoji, int value, String label) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(width: 6),
        Text('$value',
            style: BondText.hero(size: 18, color: Colors.white)),
        const SizedBox(width: 4),
        Text(label,
            style: BondText.body(size: 12, color: Colors.white.withOpacity(0.85))),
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
  const _SectionLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text, style: BondText.title(size: 16));
}

// ── Blocked app card ─────────────────────────────────────────────────────────

class _BlockedCard extends StatelessWidget {
  const _BlockedCard({
    required this.app,
    required this.pass,
    required this.mode,
    required this.onBuy,
  });
  final Map<String, dynamic> app;
  final Map<String, dynamic>? pass;
  /// 'AUTO' or 'ASK' — drives button colour + label.
  final String mode;
  final Future<void> Function(Map<String, dynamic>, int, int) onBuy;

  static const _opts = [
    ('30 min', 30, 100),
    ('1 hour', 60, 200),
    ('2 hours', 120, 400),
  ];

  @override
  Widget build(BuildContext context) {
    final name = (app['app_name'] ?? app['package_name']) as String;
    final status = pass?['status'] as String?;
    final active = pass?['is_active'] == true;
    final waiting = status == 'REQUESTED';
    final denied = status == 'DENIED';

    Color statusBg;
    String statusLabel;
    Color statusFg;
    IconData? statusIcon;

    if (active) {
      statusBg = const Color(0xFFD7F5DD);
      statusLabel = 'Unlocked!';
      statusFg = const Color(0xFF1E7A45);
      statusIcon = Icons.lock_open_rounded;
    } else if (waiting) {
      statusBg = const Color(0xFFFFF0CC);
      statusLabel = 'Waiting…';
      statusFg = const Color(0xFFA67400);
      statusIcon = Icons.hourglass_top_rounded;
    } else if (denied) {
      statusBg = const Color(0xFFFCDADA);
      statusLabel = 'Not now';
      statusFg = const Color(0xFFA32B2B);
      statusIcon = Icons.cancel_rounded;
    } else {
      statusBg = BondPalette.bg;
      statusLabel = 'Locked';
      statusFg = BondPalette.textMuted;
      statusIcon = Icons.lock_rounded;
    }

    return BondCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 44, height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: BondPalette.starGold.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.lock_rounded,
                  color: BondPalette.starGold, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(name,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: BondText.title(size: 15)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(statusIcon, size: 13, color: statusFg),
                const SizedBox(width: 4),
                Text(statusLabel,
                    style: BondText.label(size: 11, color: statusFg)),
              ]),
            ),
          ]),
          if (!active && !waiting) ...[
            const SizedBox(height: 10),
            // Mode hint above buttons so the kid knows what to expect.
            Row(children: [
              Icon(
                mode == 'AUTO' ? Icons.bolt_rounded : Icons.front_hand_rounded,
                size: 14,
                color: mode == 'AUTO' ? const Color(0xFF65C18C) : BondPalette.amberDark,
              ),
              const SizedBox(width: 4),
              Text(
                mode == 'AUTO' ? 'Instant unlock' : 'Asks your grown-up first',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: mode == 'AUTO' ? const Color(0xFF65C18C) : BondPalette.amberDark,
                ),
              ),
            ]),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _opts.map((o) {
                final label = o.$1;
                final mins = o.$2;
                final cost = o.$3;
                final isAuto = mode == 'AUTO';
                return GestureDetector(
                  onTap: () => onBuy(app, mins, cost),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: isAuto
                          ? const LinearGradient(
                              colors: [Color(0xFF65C18C), Color(0xFF3D9B66)],
                            )
                          : BondPalette.amberGradient,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: (isAuto ? const Color(0xFF65C18C) : BondPalette.amber)
                              .withOpacity(0.30),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(
                        isAuto ? Icons.bolt_rounded : Icons.front_hand_rounded,
                        size: 12,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(label,
                          style: BondText.label(
                              size: 12, color: Colors.white)),
                      const SizedBox(width: 6),
                      Container(
                        width: 1, height: 12,
                        color: Colors.white.withOpacity(0.5),
                      ),
                      const SizedBox(width: 6),
                      Text('$cost⭐',
                          style: BondText.label(
                              size: 12, color: Colors.white)),
                    ]),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Prize card ───────────────────────────────────────────────────────────────

class _PrizeCard extends StatelessWidget {
  const _PrizeCard({required this.prize, required this.onRedeem});
  final Map<String, dynamic> prize;
  final Future<void> Function(Map<String, dynamic>, String) onRedeem;

  @override
  Widget build(BuildContext context) {
    final cost = prize['gem_cost'] as int;
    final desc = prize['description'] as String? ?? '';
    return BondCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 44, height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: BondPalette.pinkGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.card_giftcard_rounded,
                  color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(prize['name'] as String,
                      style: BondText.title(size: 15)),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(desc, style: BondText.body(size: 12)),
                  ],
                ],
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: GestureDetector(
                onTap: () => onRedeem(prize, 'GEMS'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: BondPalette.gemBlue.withOpacity(0.30),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Text('$cost  💎',
                      style: BondText.title(size: 15, color: Colors.white)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: () => onRedeem(prize, 'STARS'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: BondPalette.starGold.withOpacity(0.55),
                        width: 1.5),
                  ),
                  child: Text('${cost * 1000}  ⭐',
                      style: BondText.title(
                          size: 14, color: BondPalette.textPrimary)),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

// ── Redemption row ───────────────────────────────────────────────────────────

class _RedemptionTile extends StatelessWidget {
  const _RedemptionTile({required this.r, required this.onConfirm});
  final Map<String, dynamic> r;
  final Future<void> Function(String) onConfirm;

  @override
  Widget build(BuildContext context) {
    final status = r['status'] as String;
    final paid = r['paid_currency'] == 'STARS'
        ? '${r['stars_spent']} ⭐'
        : '${r['gems_spent']} 💎';

    Color bg;
    Color fg;
    String label;
    IconData icon;
    switch (status) {
      case 'REQUESTED':
        bg = const Color(0xFFFFF0CC);
        fg = const Color(0xFFA67400);
        label = 'Waiting for grown-up';
        icon = Icons.hourglass_top_rounded;
        break;
      case 'APPROVED':
        bg = const Color(0xFFD7F5DD);
        fg = const Color(0xFF1E7A45);
        label = 'Approved — tap when you get it!';
        icon = Icons.check_circle_outline_rounded;
        break;
      case 'RECEIVED':
        bg = const Color(0xFFE3F0FF);
        fg = const Color(0xFF2B5BB8);
        label = 'Received 🎉';
        icon = Icons.celebration_rounded;
        break;
      default:
        bg = const Color(0xFFFCDADA);
        fg = const Color(0xFFA32B2B);
        label = 'Not approved (refunded)';
        icon = Icons.cancel_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg.withOpacity(0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withOpacity(0.30)),
      ),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: fg, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${r['prize_name']}  ·  $paid',
                    style: BondText.title(size: 13)),
                const SizedBox(height: 2),
                Text(label,
                    style: BondText.body(size: 11, color: fg)),
              ],
            ),
          ),
          if (status == 'APPROVED')
            ElevatedButton(
              onPressed: () => onConfirm(r['id'] as String),
              style: ElevatedButton.styleFrom(
                backgroundColor: BondPalette.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text('I got it!',
                  style: BondText.label(size: 11, color: Colors.white)),
            ),
        ],
      ),
    );
  }
}

// ── Loading skeleton ────────────────────────────────────────────────────────

class _LoadingShop extends StatelessWidget {
  const _LoadingShop();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: List.generate(3, (_) => const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: BondCard(
            child: Row(children: [
              BondSkeleton(width: 44, height: 44, radius: 14),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BondSkeleton(width: 120, height: 14),
                    SizedBox(height: 8),
                    BondSkeleton(width: 200, height: 11),
                  ],
                ),
              ),
            ]),
          ),
        )),
      ),
    );
  }
}

// ── How-to-earn help card ───────────────────────────────────────────────────

class _HowToEarnCard extends StatefulWidget {
  const _HowToEarnCard();

  @override
  State<_HowToEarnCard> createState() => _HowToEarnCardState();
}

class _HowToEarnCardState extends State<_HowToEarnCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF7DF), Color(0xFFFFEDC2)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: BondPalette.starGold.withOpacity(0.45)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => setState(() => _expanded = !_expanded),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44, height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: BondPalette.starGold.withOpacity(0.30),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Text('💡', style: TextStyle(fontSize: 24)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('How to earn Stars',
                            style: BondText.title(size: 15)),
                        const SizedBox(height: 2),
                        Text(
                          _expanded
                              ? 'Tap to hide'
                              : 'Tap to see all the ways',
                          style: BondText.body(size: 11),
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 240),
                    child: const Icon(Icons.keyboard_arrow_down_rounded,
                        color: BondPalette.amberDark),
                  ),
                ],
              ),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 240),
                crossFadeState: _expanded
                    ? CrossFadeState.showFirst
                    : CrossFadeState.showSecond,
                firstChild: Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Column(
                    children: const [
                      _EarnRow(
                        emoji: '📖',
                        title: 'First story today',
                        reward: '+20 ⭐',
                      ),
                      _EarnRow(
                        emoji: '🎨',
                        title: 'First drawing today',
                        reward: '+20 ⭐',
                      ),
                      _EarnRow(
                        emoji: '🏃',
                        title: 'First fitness today',
                        reward: '+20 ⭐',
                      ),
                      _EarnRow(
                        emoji: '🥇',
                        title: 'All 3 in one day',
                        reward: '+1 💎',
                      ),
                      _EarnRow(
                        emoji: '✅',
                        title: 'Daily quest done',
                        reward: '+5–10 ⭐',
                      ),
                      _EarnRow(
                        emoji: '🎯',
                        title: 'Co-adventure with grown-up',
                        reward: 'varies',
                      ),
                      _EarnRow(
                        emoji: '🎁',
                        title: 'Surprise gift from grown-up',
                        reward: 'up to +25 ⭐',
                      ),
                      _EarnRow(
                        emoji: '🔄',
                        title: 'Every 7th repeat',
                        reward: '+1 💎',
                      ),
                      SizedBox(height: 10),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          'Weekly cap: 50⭐ • 30💎 — after that, do more tomorrow!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 11,
                              color: BondPalette.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                ),
                secondChild: const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EarnRow extends StatelessWidget {
  const _EarnRow({
    required this.emoji,
    required this.title,
    required this.reward,
  });
  final String emoji;
  final String title;
  final String reward;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(emoji, style: const TextStyle(fontSize: 18)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: BondPalette.textPrimary),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: BondPalette.amber.withOpacity(0.45)),
            ),
            child: Text(
              reward,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: BondPalette.amberDark),
            ),
          ),
        ],
      ),
    );
  }
}
