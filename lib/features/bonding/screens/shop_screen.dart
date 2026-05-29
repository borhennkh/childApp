// Kid Shop — spend Stars and Gems.
//   * Stars  -> request temporary time on a blocked app (parent approves).
//   * Gems   -> request a real-life prize the parent set (1 gem = 1000 stars).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/storage_service.dart';
import '../data/bonding_api.dart';
import '../data/bonding_repository.dart';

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
  bool _loading = true;

  // 200 Stars per hour, pro-rata.
  static const _timeOptions = [
    ('30 min', 30, 100),
    ('1 hour', 60, 200),
    ('2 hours', 120, 400),
  ];

  String get _pairingId => context.read<BondingRepository>().pairingId ?? '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final pid = _pairingId;
    _deviceId = await _storage.getDeviceId();
    final wallet = pid.isEmpty ? {'stars': 0, 'gems': 0} : await _api.wallet(pid);
    final blocked = (_deviceId == null) ? <Map<String, dynamic>>[] : await _api.blockedApps(_deviceId!);
    final prizes = pid.isEmpty ? <Map<String, dynamic>>[] : await _api.prizes(pid);
    final passes = pid.isEmpty ? <Map<String, dynamic>>[] : await _api.timePasses(pid);
    final reds = pid.isEmpty ? <Map<String, dynamic>>[] : await _api.redemptions(pid);
    if (!mounted) return;
    setState(() {
      _stars = wallet['stars'] ?? 0;
      _gems = wallet['gems'] ?? 0;
      _blocked = blocked;
      _prizes = prizes;
      _passes = passes;
      _redemptions = reds;
      _loading = false;
    });
  }

  void _toast(String msg, {bool ok = true}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: ok ? Colors.deepPurple : Colors.redAccent,
      behavior: SnackBarBehavior.floating,
    ));
  }

  // latest pass for a package, if any
  Map<String, dynamic>? _passFor(String pkg) {
    for (final p in _passes) {
      if (p['package_name'] == pkg) return p;
    }
    return null;
  }

  Future<void> _buyTime(Map<String, dynamic> app, int minutes, int cost) async {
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
      _toast('Sent to your grown-up to approve! ⭐ held: $cost');
    }
    await _load();
  }

  Future<void> _redeem(Map<String, dynamic> prize, String currency) async {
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
    await _api.confirmReceived(id);
    _toast('Awesome — enjoy! 🎉');
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shop'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _walletHeader(),
                  const SizedBox(height: 20),
                  _sectionTitle('🔓 Unlock apps with Stars'),
                  const SizedBox(height: 8),
                  if (_blocked.isEmpty)
                    const Text('No locked apps right now.')
                  else
                    ..._blocked.map(_blockedCard),
                  const SizedBox(height: 24),
                  _sectionTitle('🎁 Prizes'),
                  const SizedBox(height: 8),
                  if (_prizes.isEmpty)
                    const Text('Your grown-up hasn\'t added prizes yet.')
                  else
                    ..._prizes.map(_prizeCard),
                  const SizedBox(height: 24),
                  _sectionTitle('📋 My requests'),
                  const SizedBox(height: 8),
                  if (_redemptions.isEmpty)
                    const Text('No prize requests yet.')
                  else
                    ..._redemptions.map(_redemptionRow),
                ],
              ),
            ),
    );
  }

  Widget _walletHeader() => Row(
        children: [
          Expanded(child: _balance('⭐', 'Stars', _stars, const Color(0xFFFFF3D6))),
          const SizedBox(width: 12),
          Expanded(child: _balance('💎', 'Gems', _gems, const Color(0xFFE3F0FF))),
        ],
      );

  Widget _balance(String emoji, String label, int v, Color bg) => Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          Text(emoji, style: const TextStyle(fontSize: 26)),
          Text('$v', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87)),
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.black54)),
        ]),
      );

  Widget _sectionTitle(String t) =>
      Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16));

  Widget _blockedCard(Map<String, dynamic> app) {
    final name = (app['app_name'] ?? app['package_name']) as String;
    final pass = _passFor(app['package_name'] as String);
    final status = pass?['status'] as String?;
    final active = pass?['is_active'] == true;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.lock, color: Colors.redAccent),
              const SizedBox(width: 8),
              Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.bold))),
              if (active)
                const Chip(label: Text('Unlocked!'), backgroundColor: Color(0xFFD7F5DD))
              else if (status == 'REQUESTED')
                const Chip(label: Text('Waiting for OK'), backgroundColor: Color(0xFFFFF0CC))
              else if (status == 'DENIED')
                const Chip(label: Text('Not now'), backgroundColor: Color(0xFFF5D7D7)),
            ]),
            if (!active && status != 'REQUESTED') ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _timeOptions
                    .map((o) => OutlinedButton(
                          onPressed: () => _buyTime(app, o.$2, o.$3),
                          child: Text('${o.$1} · ${o.$3}⭐'),
                        ))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _prizeCard(Map<String, dynamic> prize) {
    final cost = prize['gem_cost'] as int;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(prize['name'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            if ((prize['description'] as String?)?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(prize['description'] as String, style: const TextStyle(color: Colors.black54)),
              ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              ElevatedButton(
                onPressed: () => _redeem(prize, 'GEMS'),
                child: Text('$cost 💎'),
              ),
              OutlinedButton(
                onPressed: () => _redeem(prize, 'STARS'),
                child: Text('${cost * 1000} ⭐'),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _redemptionRow(Map<String, dynamic> r) {
    final status = r['status'] as String;
    final paid = r['paid_currency'] == 'STARS'
        ? '${r['stars_spent']} ⭐'
        : '${r['gems_spent']} 💎';
    String label;
    Color color;
    switch (status) {
      case 'REQUESTED':
        label = 'Waiting for grown-up';
        color = const Color(0xFFFFF0CC);
        break;
      case 'APPROVED':
        label = 'Approved — tap when you get it';
        color = const Color(0xFFD7F5DD);
        break;
      case 'RECEIVED':
        label = 'Received 🎉';
        color = const Color(0xFFE3F0FF);
        break;
      default:
        label = 'Not approved (refunded)';
        color = const Color(0xFFF5D7D7);
    }
    return Card(
      color: color,
      child: ListTile(
        title: Text('${r['prize_name']}  ·  $paid'),
        subtitle: Text(label),
        trailing: status == 'APPROVED'
            ? ElevatedButton(
                onPressed: () => _confirmReceived(r['id'] as String),
                child: const Text('I got it!'),
              )
            : null,
      ),
    );
  }
}
