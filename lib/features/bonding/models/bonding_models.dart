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

// ─── Tier 2 / Tier 3 additions — derived from the new gamification endpoints.
// Field naming mirrors the Django views' JSON so the parser is mechanical.

class LevelUnlock {
  final int level;
  final String title;
  final String emoji;
  const LevelUnlock({required this.level, required this.title, required this.emoji});

  factory LevelUnlock.fromJson(Map<String, dynamic> j) => LevelUnlock(
        level: (j['level'] ?? 0) as int,
        title: (j['title'] ?? '') as String,
        emoji: (j['emoji'] ?? '⭐') as String,
      );
}

class ChildLevelInfo {
  final int level;
  final String title;
  final String emoji;
  final int lifetimeStars;
  final int starsIntoLevel;
  final int starsToNextLevel;
  final List<LevelUnlock> unlocks;

  const ChildLevelInfo({
    required this.level,
    required this.title,
    required this.emoji,
    required this.lifetimeStars,
    required this.starsIntoLevel,
    required this.starsToNextLevel,
    required this.unlocks,
  });

  factory ChildLevelInfo.empty() => const ChildLevelInfo(
        level: 0, title: 'Sprout', emoji: '🌱',
        lifetimeStars: 0, starsIntoLevel: 0, starsToNextLevel: 10,
        unlocks: <LevelUnlock>[],
      );

  factory ChildLevelInfo.fromJson(Map<String, dynamic> j) => ChildLevelInfo(
        level: (j['level'] ?? 0) as int,
        title: (j['title'] ?? 'Sprout') as String,
        emoji: (j['emoji'] ?? '🌱') as String,
        lifetimeStars: (j['lifetime_stars'] ?? 0) as int,
        starsIntoLevel: (j['stars_into_level'] ?? 0) as int,
        starsToNextLevel: (j['stars_to_next_level'] ?? 0) as int,
        unlocks: ((j['unlocks'] as List?) ?? const [])
            .map((e) => LevelUnlock.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class AchievementBadge {
  final String key;
  final String title;
  final String emoji;
  final String description;
  final bool unlocked;
  final DateTime? unlockedAt;

  const AchievementBadge({
    required this.key,
    required this.title,
    required this.emoji,
    required this.description,
    required this.unlocked,
    this.unlockedAt,
  });

  factory AchievementBadge.fromJson(Map<String, dynamic> j) => AchievementBadge(
        key: (j['key'] ?? '') as String,
        title: (j['title'] ?? '') as String,
        emoji: (j['emoji'] ?? '🏅') as String,
        description: (j['description'] ?? '') as String,
        unlocked: j['unlocked'] == true,
        unlockedAt: j['unlocked_at'] != null
            ? DateTime.tryParse(j['unlocked_at'] as String)
            : null,
      );
}

class DailyQuest {
  final String key;
  final String title;
  final String emoji;
  final String description;
  final int progress;
  final int target;
  final bool completed;
  final int rewardStars;
  final int rewardGems;

  const DailyQuest({
    required this.key,
    required this.title,
    required this.emoji,
    required this.description,
    required this.progress,
    required this.target,
    required this.completed,
    required this.rewardStars,
    required this.rewardGems,
  });

  factory DailyQuest.fromJson(Map<String, dynamic> j) => DailyQuest(
        key: (j['key'] ?? '') as String,
        title: (j['title'] ?? '') as String,
        emoji: (j['emoji'] ?? '⭐') as String,
        description: (j['description'] ?? '') as String,
        progress: (j['progress'] ?? 0) as int,
        target: (j['target'] ?? 1) as int,
        completed: j['completed'] == true,
        rewardStars: (j['reward_stars'] ?? 0) as int,
        rewardGems: (j['reward_gems'] ?? 0) as int,
      );

  double get progressFraction =>
      target == 0 ? 0 : (progress / target).clamp(0.0, 1.0).toDouble();
}

class CustomTaskItem {
  final String id;
  final String name;
  final String description;
  final String emoji;
  final int rewardStars;
  final int rewardGems;
  final String frequency; // DAILY | WEEKLY | ONE_TIME
  final bool active;
  final bool canClaimNow;

  const CustomTaskItem({
    required this.id,
    required this.name,
    required this.description,
    required this.emoji,
    required this.rewardStars,
    required this.rewardGems,
    required this.frequency,
    required this.active,
    required this.canClaimNow,
  });

  factory CustomTaskItem.fromJson(Map<String, dynamic> j) => CustomTaskItem(
        id: (j['id'] ?? '') as String,
        name: (j['name'] ?? '') as String,
        description: (j['description'] ?? '') as String,
        emoji: (j['emoji'] ?? '✅') as String,
        rewardStars: (j['reward_stars'] ?? 0) as int,
        rewardGems: (j['reward_gems'] ?? 0) as int,
        frequency: (j['frequency'] ?? 'DAILY') as String,
        active: j['active'] == true,
        canClaimNow: j['can_claim_now'] == true,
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
