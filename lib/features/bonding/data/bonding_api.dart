// HTTP client for the Django gamification + psychiatrist surface.
//
// Reuses the project's `DioClient` settings (timeouts, logging) but points at
// `djangoBaseUrl` since the v2 routes live inside the monitoring service.

import 'package:dio/dio.dart';

import '../../../core/constants/app_constants.dart';
import '../models/bonding_models.dart';

class BondingApi {
  BondingApi() : _dio = Dio(BaseOptions(
          baseUrl: AppConstants.djangoBaseUrl.endsWith('/') ? AppConstants.djangoBaseUrl : '${AppConstants.djangoBaseUrl}/',
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 20),
          contentType: Headers.jsonContentType,
          validateStatus: (s) => s != null && s < 500,
        ));

  final Dio _dio;

  // ── Bonding config ────────────────────────────────────────────────────
  Future<BondingConfig> bondingConfig(String pairingId) async {
    final r = await _dio.get('v2/gamification/core/pairing/$pairingId/bonding-config');
    if (r.statusCode == 200 && r.data is Map) {
      return BondingConfig.fromJson(Map<String, dynamic>.from(r.data as Map));
    }
    return BondingConfig.disabled;
  }

  // ── Vault ─────────────────────────────────────────────────────────────
  Future<FamilyVault?> vaultFor(String pairingId) async {
    final r = await _dio.get('v2/gamification/vault/$pairingId');
    if (r.statusCode == 200 && r.data is Map) {
      return FamilyVault.fromJson(Map<String, dynamic>.from(r.data as Map));
    }
    return null;
  }

  // ── Kudos ─────────────────────────────────────────────────────────────
  Future<List<Kudos>> kudosFor(String pairingId) async {
    final r = await _dio.get('v2/gamification/kudos/$pairingId');
    if (r.statusCode == 200 && r.data is List) {
      return (r.data as List)
          .map((e) => Kudos.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const <Kudos>[];
  }

  Future<int> unseenKudosCount(String recipientId) async {
    final r = await _dio.get('v2/gamification/kudos/unseen/$recipientId');
    if (r.statusCode == 200 && r.data is Map) {
      return ((r.data as Map)['unseen'] ?? 0) as int;
    }
    return 0;
  }

  Future<void> markKudosSeen(String kudosId) async {
    await _dio.patch('v2/gamification/kudos/$kudosId/seen');
  }

  // ── Streaks ───────────────────────────────────────────────────────────
  Future<List<FamilyStreak>> streaksFor(String pairingId) async {
    final r = await _dio.get('v2/gamification/streak/$pairingId');
    if (r.statusCode == 200 && r.data is List) {
      return (r.data as List)
          .map((e) => FamilyStreak.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const <FamilyStreak>[];
  }

  // ── Surprise Gifts ────────────────────────────────────────────────────
  Future<List<SurpriseGift>> giftHistory(String pairingId) async {
    final r = await _dio.get('v2/gamification/surprise/history/$pairingId');
    if (r.statusCode == 200 && r.data is List) {
      return (r.data as List)
          .map((e) => SurpriseGift.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const <SurpriseGift>[];
  }

  Future<void> markGiftSeen(String giftId) async {
    await _dio.patch('v2/gamification/surprise/$giftId/seen');
  }

  // ── Co-Adventures ─────────────────────────────────────────────────────
  Future<List<CoAdventure>> activeAdventures(String pairingId) async {
    final r = await _dio.get('v2/gamification/co-adventure/active/$pairingId');
    if (r.statusCode == 200 && r.data is List) {
      return (r.data as List)
          .map((e) => CoAdventure.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const <CoAdventure>[];
  }

  Future<List<CoAdventure>> adventureLog(String pairingId) async {
    final r = await _dio.get('v2/gamification/co-adventure/log/$pairingId');
    if (r.statusCode == 200 && r.data is List) {
      return (r.data as List)
          .map((e) => CoAdventure.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const <CoAdventure>[];
  }

  Future<void> childCompleteAdventure(String advId) async {
    await _dio.patch('v2/gamification/co-adventure/$advId/child-complete');
  }

  // ── Stars / Gems score ─────────────────────────────────────────────────
  Future<Map<String, int>> score(String pairingId) async {
    final r = await _dio.get('v2/gamification/score/$pairingId');
    // ignore: avoid_print
    print('🏅 score() status=${r.statusCode} body=${r.data}');
    if (r.statusCode == 200 && r.data is Map) {
      final m = Map<String, dynamic>.from(r.data as Map);
      return {
        'stars': (m['stars'] ?? 0) as int,
        'gems': (m['gems'] ?? 0) as int,
      };
    }
    return const {'stars': 0, 'gems': 0};
  }

  // ── Shop: wallet ────────────────────────────────────────────────────────
  Future<Map<String, int>> wallet(String pairingId) async {
    final r = await _dio.get('v2/gamification/wallet/$pairingId');
    if (r.statusCode == 200 && r.data is Map) {
      final m = Map<String, dynamic>.from(r.data as Map);
      return {'stars': (m['stars'] ?? 0) as int, 'gems': (m['gems'] ?? 0) as int};
    }
    return const {'stars': 0, 'gems': 0};
  }

  // ── Shop: blocked apps (from the monitoring commands surface) ─────────────
  Future<List<Map<String, dynamic>>> blockedApps(String deviceId) async {
    final r = await _dio.get('commands/blocked', queryParameters: {'device_id': deviceId});
    if (r.statusCode == 200 && r.data is Map) {
      final list = (r.data as Map)['blocked_apps'] as List? ?? const [];
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return const [];
  }

  // ── Shop: time passes (Stars -> blocked-app time) ─────────────────────────
  Future<Map<String, dynamic>> requestTimePass({
    required String pairingId,
    required String deviceId,
    required String packageName,
    required String appName,
    required int minutes,
  }) async {
    final r = await _dio.post('v2/gamification/timepass/request', data: {
      'pairing_id': pairingId,
      'device_id': deviceId,
      'package_name': packageName,
      'app_name': appName,
      'minutes': minutes,
    });
    if ((r.statusCode == 201 || r.statusCode == 200) && r.data is Map) {
      return Map<String, dynamic>.from(r.data as Map);
    }
    return {'detail': (r.data is Map) ? (r.data as Map)['detail'] : 'error'};
  }

  /// HYBRID shop: list per-app approval-mode policies for this pairing so
  /// the Shop screen can render "Buy now" vs "Ask permission" buttons
  /// based on what the parent has pre-authorised.
  Future<List<Map<String, dynamic>>> timePassPolicies(String pairingId) async {
    final r = await _dio.get('v2/gamification/timepass/policy/$pairingId');
    if (r.statusCode == 200 && r.data is Map) {
      final list = (r.data as Map)['policies'] as List? ?? const [];
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return const [];
  }

  Future<List<Map<String, dynamic>>> timePasses(String pairingId) async {
    final r = await _dio.get('v2/gamification/timepass/$pairingId');
    if (r.statusCode == 200 && r.data is List) {
      return (r.data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return const [];
  }

  // ── Shop: prizes (Gems/Stars -> real-life rewards) ────────────────────────
  Future<List<Map<String, dynamic>>> prizes(String pairingId) async {
    final r = await _dio.get('v2/gamification/prizes/$pairingId');
    if (r.statusCode == 200 && r.data is List) {
      return (r.data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> redeemPrize({
    required String pairingId,
    required String prizeId,
    required String currency, // 'GEMS' | 'STARS'
  }) async {
    final r = await _dio.post('v2/gamification/prizes/redeem', data: {
      'pairing_id': pairingId,
      'prize_id': prizeId,
      'currency': currency,
    });
    if ((r.statusCode == 201 || r.statusCode == 200) && r.data is Map) {
      return Map<String, dynamic>.from(r.data as Map);
    }
    return {'detail': (r.data is Map) ? (r.data as Map)['detail'] : 'error'};
  }

  Future<List<Map<String, dynamic>>> redemptions(String pairingId) async {
    final r = await _dio.get('v2/gamification/redemptions/$pairingId');
    if (r.statusCode == 200 && r.data is List) {
      return (r.data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return const [];
  }

  Future<void> confirmReceived(String redemptionId) async {
    await _dio.post('v2/gamification/redemptions/$redemptionId/received');
  }

  // ── Daily activity reward (reading / drawing / fitness) ─────────────────
  Future<Map<String, dynamic>> completeActivity({
    required String pairingId,
    required String childId,
    required String activityType,
  }) async {
    final r = await _dio.post('v2/gamification/activity/complete', data: {
      'pairing_id': pairingId,
      'child_id': childId,
      'activity_type': activityType,
    });
    // ignore: avoid_print
    print('🎯 completeActivity($activityType) status=${r.statusCode} body=${r.data}');
    if (r.statusCode == 200 && r.data is Map) {
      return Map<String, dynamic>.from(r.data as Map);
    }
    return const {};
  }

  // ── Engagement scoring ─────────────────────────────────────────────────
  Future<Map<String, dynamic>> postEngagement({
    required String pairingId,
    required String childId,
    required String activityType,
    required Map<String, dynamic> signals,
    int rewardStars = 0,
    String? idempotencyKey,
  }) async {
    final body = <String, dynamic>{
      'pairing_id': pairingId,
      'child_id': childId,
      'activity_type': activityType,
      'signals': signals,
      'reward_stars': rewardStars,
    };
    if (idempotencyKey != null) body['idempotency_key'] = idempotencyKey;
    final r = await _dio.post('v2/gamification/engagement/score', data: body);
    if (r.statusCode == 200 && r.data is Map) {
      return Map<String, dynamic>.from(r.data as Map);
    }
    return const {};
  }

  // ── Child level (Tier 2 / Phase F) ─────────────────────────────────────
  Future<ChildLevelInfo> level(String pairingId) async {
    final r = await _dio.get('v2/gamification/level/$pairingId');
    if (r.statusCode == 200 && r.data is Map) {
      return ChildLevelInfo.fromJson(Map<String, dynamic>.from(r.data as Map));
    }
    return ChildLevelInfo.empty();
  }

  // ── Pity counter (Tier 2 / Phase E) ────────────────────────────────────
  /// Returns: { 'STORY': 7, 'DRAWING': 5, 'FITNESS': 7 } — repeats until next gem.
  Future<Map<String, int>> pityProgress(String childId) async {
    final r = await _dio.get('v2/gamification/activity/pity/$childId');
    if (r.statusCode == 200 && r.data is Map) {
      return Map<String, dynamic>.from(r.data as Map).map(
        (k, v) => MapEntry(k, (v ?? 0) as int),
      );
    }
    return const {};
  }

  // ── Achievement badges (Tier 2 / Phase G) ──────────────────────────────
  Future<List<AchievementBadge>> achievements(String pairingId) async {
    final r = await _dio.get('v2/gamification/achievements/$pairingId');
    if (r.statusCode == 200 && r.data is Map) {
      final list = (r.data as Map)['achievements'] as List? ?? const [];
      return list
          .map((e) => AchievementBadge.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const <AchievementBadge>[];
  }

  // ── Daily quests (Tier 2 / Phase I) ────────────────────────────────────
  Future<List<DailyQuest>> todaysQuests(String pairingId) async {
    final r = await _dio.get('v2/gamification/quests/today/$pairingId');
    if (r.statusCode == 200 && r.data is Map) {
      final list = (r.data as Map)['quests'] as List? ?? const [];
      return list
          .map((e) => DailyQuest.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const <DailyQuest>[];
  }

  // ── Custom tasks (Tier 3 / Phase M) — kid side ─────────────────────────
  Future<List<CustomTaskItem>> customTasks(String pairingId) async {
    final r = await _dio.get('v2/gamification/custom-tasks/$pairingId');
    if (r.statusCode == 200 && r.data is Map) {
      final list = (r.data as Map)['tasks'] as List? ?? const [];
      return list
          .map((e) => CustomTaskItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const <CustomTaskItem>[];
  }

  Future<Map<String, dynamic>> claimCustomTask(String taskId) async {
    final r = await _dio.post('v2/gamification/custom-tasks/$taskId/claim');
    if ((r.statusCode == 200 || r.statusCode == 201) && r.data is Map) {
      return Map<String, dynamic>.from(r.data as Map);
    }
    return {'detail': (r.data is Map) ? (r.data as Map)['detail'] : 'error'};
  }

  // ── Push token registration (Tier 3 / Phase O) ─────────────────────────
  Future<bool> registerPushToken({
    required String ownerId,
    required String ownerRole, // 'CHILD' | 'PARENT'
    required String token,
    String platform = 'ANDROID',
  }) async {
    final r = await _dio.post('v2/gamification/push/devices', data: {
      'owner_id': ownerId,
      'owner_role': ownerRole,
      'token': token,
      'platform': platform,
    });
    return r.statusCode == 200 || r.statusCode == 201;
  }
}

