// HTTP client for the Django gamification + psychiatrist surface.
//
// Reuses the project's `DioClient` settings (timeouts, logging) but points at
// `djangoBaseUrl` since the v2 routes live inside the monitoring service.

import 'package:dio/dio.dart';

import '../../../core/constants/app_constants.dart';
import '../models/bonding_models.dart';

class BondingApi {
  BondingApi() : _dio = Dio(BaseOptions(
          baseUrl: AppConstants.djangoBaseUrl,
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 20),
          contentType: Headers.jsonContentType,
          validateStatus: (s) => s != null && s < 500,
        ));

  final Dio _dio;

  // ── Bonding config ────────────────────────────────────────────────────
  Future<BondingConfig> bondingConfig(String pairingId) async {
    final r = await _dio.get('/v2/gamification/core/pairing/$pairingId/bonding-config');
    if (r.statusCode == 200 && r.data is Map) {
      return BondingConfig.fromJson(Map<String, dynamic>.from(r.data as Map));
    }
    return BondingConfig.disabled;
  }

  // ── Vault ─────────────────────────────────────────────────────────────
  Future<FamilyVault?> vaultFor(String pairingId) async {
    final r = await _dio.get('/v2/gamification/vault/$pairingId');
    if (r.statusCode == 200 && r.data is Map) {
      return FamilyVault.fromJson(Map<String, dynamic>.from(r.data as Map));
    }
    return null;
  }

  // ── Kudos ─────────────────────────────────────────────────────────────
  Future<List<Kudos>> kudosFor(String pairingId) async {
    final r = await _dio.get('/v2/gamification/kudos/$pairingId');
    if (r.statusCode == 200 && r.data is List) {
      return (r.data as List)
          .map((e) => Kudos.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const <Kudos>[];
  }

  Future<int> unseenKudosCount(String recipientId) async {
    final r = await _dio.get('/v2/gamification/kudos/unseen/$recipientId');
    if (r.statusCode == 200 && r.data is Map) {
      return ((r.data as Map)['unseen'] ?? 0) as int;
    }
    return 0;
  }

  Future<void> markKudosSeen(String kudosId) async {
    await _dio.patch('/v2/gamification/kudos/$kudosId/seen');
  }

  // ── Streaks ───────────────────────────────────────────────────────────
  Future<List<FamilyStreak>> streaksFor(String pairingId) async {
    final r = await _dio.get('/v2/gamification/streak/$pairingId');
    if (r.statusCode == 200 && r.data is List) {
      return (r.data as List)
          .map((e) => FamilyStreak.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const <FamilyStreak>[];
  }

  // ── Surprise Gifts ────────────────────────────────────────────────────
  Future<List<SurpriseGift>> giftHistory(String pairingId) async {
    final r = await _dio.get('/v2/gamification/surprise/history/$pairingId');
    if (r.statusCode == 200 && r.data is List) {
      return (r.data as List)
          .map((e) => SurpriseGift.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const <SurpriseGift>[];
  }

  Future<void> markGiftSeen(String giftId) async {
    await _dio.patch('/v2/gamification/surprise/$giftId/seen');
  }

  // ── Co-Adventures ─────────────────────────────────────────────────────
  Future<List<CoAdventure>> activeAdventures(String pairingId) async {
    final r = await _dio.get('/v2/gamification/co-adventure/active/$pairingId');
    if (r.statusCode == 200 && r.data is List) {
      return (r.data as List)
          .map((e) => CoAdventure.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const <CoAdventure>[];
  }

  Future<List<CoAdventure>> adventureLog(String pairingId) async {
    final r = await _dio.get('/v2/gamification/co-adventure/log/$pairingId');
    if (r.statusCode == 200 && r.data is List) {
      return (r.data as List)
          .map((e) => CoAdventure.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const <CoAdventure>[];
  }

  Future<void> childCompleteAdventure(String advId) async {
    await _dio.patch('/v2/gamification/co-adventure/$advId/child-complete');
  }

  // ── Engagement scoring ─────────────────────────────────────────────────
  Future<Map<String, dynamic>> postEngagement({
    required String pairingId,
    required String childId,
    required String activityType,
    required Map<String, dynamic> signals,
    int rewardStars = 0,
  }) async {
    final r = await _dio.post('/v2/gamification/engagement/score', data: {
      'pairing_id': pairingId,
      'child_id': childId,
      'activity_type': activityType,
      'signals': signals,
      'reward_stars': rewardStars,
    });
    if (r.statusCode == 200 && r.data is Map) {
      return Map<String, dynamic>.from(r.data as Map);
    }
    return const {};
  }
}
