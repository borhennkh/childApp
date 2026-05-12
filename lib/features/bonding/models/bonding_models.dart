// Data models for the v2 gamification / bonding feature.
//
// Field naming mirrors the Django gamification service exactly so that JSON
// round-trips without bespoke mappers.

enum AgeGroup { toddler, junior, tween }

AgeGroup ageGroupFrom(String? raw) {
  switch (raw) {
    case 'TODDLER':
      return AgeGroup.toddler;
    case 'TWEEN':
      return AgeGroup.tween;
    default:
      return AgeGroup.junior;
  }
}

class BondingConfig {
  final bool bondingEnabled;
  final AgeGroup ageGroup;
  final String? parentAvatarId;
  final String? activeVaultId;

  const BondingConfig({
    required this.bondingEnabled,
    required this.ageGroup,
    this.parentAvatarId,
    this.activeVaultId,
  });

  factory BondingConfig.fromJson(Map<String, dynamic> j) => BondingConfig(
        bondingEnabled: j['bondingEnabled'] == true,
        ageGroup: ageGroupFrom(j['ageGroup'] as String?),
        parentAvatarId: j['parentAvatarId'] as String?,
        activeVaultId: j['activeVaultId'] as String?,
      );

  static const disabled = BondingConfig(
    bondingEnabled: false,
    ageGroup: AgeGroup.junior,
  );
}

class FamilyVault {
  final String id;
  final String description;
  final int targetBondTokens;
  final int currentBondTokens;
  final String status; // ACTIVE / COMPLETE / EXPIRED
  final String realWorldReward;
  final int progressPct;

  const FamilyVault({
    required this.id,
    required this.description,
    required this.targetBondTokens,
    required this.currentBondTokens,
    required this.status,
    required this.realWorldReward,
    required this.progressPct,
  });

  factory FamilyVault.fromJson(Map<String, dynamic> j) => FamilyVault(
        id: j['id'] as String,
        description: (j['description'] ?? '') as String,
        targetBondTokens: (j['target_bond_tokens'] ?? 0) as int,
        currentBondTokens: (j['current_bond_tokens'] ?? 0) as int,
        status: (j['status'] ?? 'ACTIVE') as String,
        realWorldReward: (j['real_world_reward'] ?? '') as String,
        progressPct: (j['progress_pct'] ?? 0) as int,
      );
}

class Kudos {
  final String id;
  final String senderId;
  final String senderRole;
  final String type;
  final String? mediaUrl;
  final String? presetKey;
  final String? message;
  final DateTime sentAt;
  final DateTime? seenAt;
  final String safetyStatus;

  const Kudos({
    required this.id,
    required this.senderId,
    required this.senderRole,
    required this.type,
    this.mediaUrl,
    this.presetKey,
    this.message,
    required this.sentAt,
    this.seenAt,
    required this.safetyStatus,
  });

  factory Kudos.fromJson(Map<String, dynamic> j) => Kudos(
        id: j['id'] as String,
        senderId: (j['sender_id'] ?? '') as String,
        senderRole: (j['sender_role'] ?? 'PARENT') as String,
        type: j['type'] as String,
        mediaUrl: j['media_url'] as String?,
        presetKey: j['preset_key'] as String?,
        message: j['message'] as String?,
        sentAt: DateTime.tryParse(j['sent_at'] as String? ?? '') ?? DateTime.now(),
        seenAt: j['seen_at'] != null ? DateTime.tryParse(j['seen_at'] as String) : null,
        safetyStatus: (j['safety_status'] ?? 'APPROVED') as String,
      );
}

class FamilyStreak {
  final String streakType; // SYNC_DAY / KINDNESS_ACT / CO_ADVENTURE_WIN
  final int currentCount;
  final int longestCount;
  final DateTime? lastActivityAt;

  const FamilyStreak({
    required this.streakType,
    required this.currentCount,
    required this.longestCount,
    this.lastActivityAt,
  });

  factory FamilyStreak.fromJson(Map<String, dynamic> j) => FamilyStreak(
        streakType: j['streak_type'] as String,
        currentCount: (j['current_count'] ?? 0) as int,
        longestCount: (j['longest_count'] ?? 0) as int,
        lastActivityAt: j['last_activity_at'] != null
            ? DateTime.tryParse(j['last_activity_at'] as String)
            : null,
      );
}

class SurpriseGift {
  final String id;
  final int stars;
  final String? itemKey;
  final String voiceNote;
  final String status;
  final DateTime createdAt;

  const SurpriseGift({
    required this.id,
    required this.stars,
    this.itemKey,
    required this.voiceNote,
    required this.status,
    required this.createdAt,
  });

  factory SurpriseGift.fromJson(Map<String, dynamic> j) => SurpriseGift(
        id: j['id'] as String,
        stars: (j['stars'] ?? 0) as int,
        itemKey: j['item_key'] as String?,
        voiceNote: (j['voice_note'] ?? '') as String,
        status: (j['status'] ?? 'PENDING') as String,
        createdAt: DateTime.tryParse(j['created_at'] as String? ?? '') ?? DateTime.now(),
      );
}

class CoAdventure {
  final String id;
  final String title;
  final String description;
  final String status;
  final int rewardStars;
  final int rewardGems;

  const CoAdventure({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.rewardStars,
    required this.rewardGems,
  });

  factory CoAdventure.fromJson(Map<String, dynamic> j) => CoAdventure(
        id: j['id'] as String,
        title: (j['title'] ?? '') as String,
        description: (j['description'] ?? '') as String,
        status: (j['status'] ?? 'PENDING') as String,
        rewardStars: (j['reward_stars'] ?? 0) as int,
        rewardGems: (j['reward_gems'] ?? 0) as int,
      );
}
