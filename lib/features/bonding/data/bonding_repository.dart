// BondingRepository — the spec calls for "vault state, kudos unread count,
// active co-adventures, family streak states". Built on ChangeNotifier so it
// drops straight into the existing Provider tree alongside AuthService.
//
// Auto-refresh on app-foreground happens by calling `refreshAll()` from the
// app lifecycle listener.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/bonding_models.dart';
import 'bonding_api.dart';

class BondingRepository extends ChangeNotifier {
  BondingRepository({BondingApi? api}) : _api = api ?? BondingApi();

  final BondingApi _api;

  // Identity wiring — set once per session (after pairing complete).
  String? _pairingId;
  String? _childId;

  void bindIdentity({required String pairingId, required String childId}) {
    if (_pairingId == pairingId && _childId == childId) return;
    _pairingId = pairingId;
    _childId = childId;
    // Defer the refresh so this can be safely called from a provider `update`
    // / widget build without triggering notifyListeners during build.
    Future.microtask(refreshAll);
  }

  // ── Cached state ──────────────────────────────────────────────────────
  BondingConfig _config = BondingConfig.disabled;
  FamilyVault? _vault;
  List<Kudos> _kudos = const [];
  int _kudosUnread = 0;
  List<FamilyStreak> _streaks = const [];
  List<CoAdventure> _active = const [];
  List<SurpriseGift> _pendingGifts = const [];
  List<CustomTaskItem> _customTasks = const [];
  int _stars = 0;
  int _gems = 0;
  bool _loading = false;
  String? _error;

  int get stars => _stars;
  int get gems => _gems;
  String? get pairingId => _pairingId;
  BondingConfig get config => _config;
  FamilyVault? get vault => _vault;
  List<Kudos> get kudos => _kudos;
  int get kudosUnread => _kudosUnread;
  List<FamilyStreak> get streaks => _streaks;
  List<CoAdventure> get activeAdventures => _active;
  List<SurpriseGift> get pendingGifts => _pendingGifts;
  List<CustomTaskItem> get customTasks => _customTasks;
  bool get loading => _loading;
  String? get error => _error;
  bool get bondingEnabled => _config.bondingEnabled;
  AgeGroup get ageGroup => _config.ageGroup;

  // ── Refresh ───────────────────────────────────────────────────────────
  Future<void> refreshAll() async {
    if (_pairingId == null || _childId == null) {
      debugPrint('🟡 BondingRepository.refreshAll skipped — identity not bound '
          '(pairingId=$_pairingId, childId=$_childId)');
      return;
    }
    debugPrint('🔄 BondingRepository.refreshAll for pairingId=$_pairingId');
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _config = await _api.bondingConfig(_pairingId!);
      debugPrint('   bondingConfig.bondingEnabled=${_config.bondingEnabled}');
      // Don't fetch the rest if disabled — saves a few requests.
      if (_config.bondingEnabled) {
        final results = await Future.wait<dynamic>([
          _api.vaultFor(_pairingId!),
          _api.kudosFor(_pairingId!),
          _api.unseenKudosCount(_childId!),
          _api.streaksFor(_pairingId!),
          _api.activeAdventures(_pairingId!),
          _api.giftHistory(_pairingId!),
          _api.wallet(_pairingId!), // spendable balance (earned minus shop spends)
          _api.customTasks(_pairingId!), // parent-defined chores for the kid
        ]);
        _vault = results[0] as FamilyVault?;
        _kudos = results[1] as List<Kudos>;
        _kudosUnread = results[2] as int;
        _streaks = results[3] as List<FamilyStreak>;
        _active = results[4] as List<CoAdventure>;
        final gifts = results[5] as List<SurpriseGift>;
        _pendingGifts = gifts.where((g) => g.status == 'PENDING').toList();
        final sc = results[6] as Map<String, int>;
        _stars = sc['stars'] ?? 0;
        _gems = sc['gems'] ?? 0;
        _customTasks = results[7] as List<CustomTaskItem>;
        debugPrint('   loaded: vault=${_vault != null}, kudos=${_kudos.length}, '
            'streaks=${_streaks.length}, adventures=${_active.length}, '
            'gifts=${_pendingGifts.length}, stars=$_stars, gems=$_gems, '
            'custom_tasks=${_customTasks.length}');
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('🔴 BondingRepository.refreshAll error: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> markKudosSeen(String id) async {
    await _api.markKudosSeen(id);
    _kudosUnread = (_kudosUnread - 1).clamp(0, 99);
    notifyListeners();
  }

  /// Claim a parent-defined custom task. Returns the granted Stars (0 on
  /// failure). Refreshes the full state so the new wallet + cooldown
  /// `can_claim_now` flag propagate to the UI immediately.
  Future<int> claimCustomTask(String taskId) async {
    final r = await _api.claimCustomTask(taskId);
    if (r.containsKey('stars_awarded')) {
      await refreshAll();
      return (r['stars_awarded'] ?? 0) as int;
    }
    return 0;
  }

  Future<void> markGiftSeen(String id) async {
    await _api.markGiftSeen(id);
    _pendingGifts = _pendingGifts.where((g) => g.id != id).toList();
    notifyListeners();
  }

  Future<void> markAdventureChildDone(String advId) async {
    await _api.childCompleteAdventure(advId);
    await refreshAll();
  }

  /// Reward the child for finishing a main activity (reading/drawing/fitness).
  /// Returns the backend reward result ({stars_awarded, gems_awarded,
  /// first_time_today, all_three_bonus}) and refreshes the cached state.
  Future<Map<String, dynamic>> completeActivity(String activityType) async {
    if (_pairingId == null || _childId == null) {
      debugPrint('🟡 completeActivity skipped — identity not bound');
      return const {};
    }
    final res = await _api.completeActivity(
      pairingId: _pairingId!,
      childId: _childId!,
      activityType: activityType,
    );
    await refreshAll();
    return res;
  }

  Future<Map<String, dynamic>> reportEngagement({
    required String activityType,
    required Map<String, dynamic> signals,
    int rewardStars = 0,
  }) async {
    if (_pairingId == null || _childId == null) return const {};
    return _api.postEngagement(
      pairingId: _pairingId!,
      childId: _childId!,
      activityType: activityType,
      signals: signals,
      rewardStars: rewardStars,
    );
  }
}
