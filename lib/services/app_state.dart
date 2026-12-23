import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/attendance_state.dart';
import '../models/daily_mission.dart';
import '../models/grim_character.dart';
import '../models/school_ranking.dart';
import 'firebase_ranking_service.dart';
import 'rewarded_ad_service.dart';

class AppState extends ChangeNotifier {
  static const _keyCharacters = 'grimmon_characters_v1';
  static const _keyTickets = 'grimmon_tickets_v1';
  static const _keyLastRefillDate = 'grimmon_last_refill_v1';
  static const _keyFavoriteId = 'grimmon_favorite_id_v1';
  static const _keyMyInviteCode = 'grimmon_my_invite_code_v1';
  static const _keyRedeemedCodes = 'grimmon_redeemed_codes_v1';
  static const _keyGeminiApiKey = 'grimmon_gemini_api_key_v1';
  static const _keyFirebaseProjectId = 'grimmon_firebase_project_id_v1';
  static const _keySchools = 'grimmon_schools_v1';
  static const _keyMySchoolId = 'grimmon_my_school_id_v1';
  static const _keyMissions = 'grimmon_daily_missions_v1';
  static const _keyMissionDate = 'grimmon_mission_date_v1';
  static const _keyAllClearClaimed = 'grimmon_all_clear_claimed_v1';
  static const _keyAttendanceStreak = 'grimmon_attendance_streak_v1';
  static const _keyLastAttendanceDate = 'grimmon_last_attendance_date_v1';
  static const _keyRewardViewsToday = 'grimmon_reward_views_today_v1';
  static const _keyRewardViewDate = 'grimmon_reward_view_date_v1';
  static const _keyBlockedSchoolIds = 'grimmon_blocked_school_ids_v1';
  static const _keyReportedItems = 'grimmon_reported_items_v1';

  SharedPreferences? _prefs;
  List<GrimCharacter> _characters = [];
  int _tickets = 5;
  String? _favoriteId;
  String _myInviteCode = 'GRIM777';
  List<String> _redeemedCodes = [];
  String _geminiApiKey = '';
  String _firebaseProjectId = '';
  bool _syncingSchools = false;
  List<SchoolEntry> _schools = SchoolEntry.defaultSchools();
  String? _mySchoolId;
  List<DailyMission> _missions = DailyMission.freshList();
  bool _allClearClaimed = false;
  int _attendanceStreak = 0; // 0..7
  String? _lastAttendanceDate;
  int _rewardViewsToday = 0;
  List<String> _blockedSchoolIds = [];
  List<String> _reportedItems = [];
  bool _initialized = false;

  List<GrimCharacter> get characters => List.unmodifiable(_characters);
  int get tickets => _tickets;
  String get myInviteCode => _myInviteCode;
  String get geminiApiKey => _geminiApiKey;
  bool get hasGeminiKey => _geminiApiKey.trim().isNotEmpty;
  String get firebaseProjectId => _firebaseProjectId;
  bool get hasFirebaseProject => _firebaseProjectId.trim().isNotEmpty;
  bool get syncingSchools => _syncingSchools;
  bool get initialized => _initialized;

  List<DailyMission> get missions => List.unmodifiable(_missions);
  bool get allClearClaimed => _allClearClaimed;
  bool get canClaimAllClear =>
      !_allClearClaimed && _missions.every((m) => m.isCompleted);
  int get unclaimedMissionCount =>
      _missions.where((m) => m.canClaim).length + (canClaimAllClear ? 1 : 0);

  String get _todayKey => DateTime.now().toIso8601String().substring(0, 10);
  int get attendanceStreak => _attendanceStreak;
  bool get hasCheckedInToday => _lastAttendanceDate == _todayKey;
  int get nextAttendanceDay => (_attendanceStreak % 7) + 1;
  AttendanceReward get nextAttendanceReward =>
      AttendanceReward.sevenDayTable[nextAttendanceDay - 1];
  int get remainingRewardViews =>
      max(0, RewardedAdService.dailyLimit - _rewardViewsToday);
  List<String> get blockedSchoolIds => List.unmodifiable(_blockedSchoolIds);
  List<String> get reportedItems => List.unmodifiable(_reportedItems);

  List<SchoolEntry> get rankedSchools {
    final copy = _schools
        .where((s) => !_blockedSchoolIds.contains(s.id))
        .toList();
    copy.sort((a, b) => b.score.compareTo(a.score));
    return copy;
  }

  List<SchoolEntry> rankedSchoolsByLevel(SchoolLevel? level) {
    final all = rankedSchools;
    if (level == null) return all;
    return all.where((s) => s.level == level).toList();
  }

  SchoolEntry? get mySchool {
    if (_mySchoolId == null) return null;
    final found = _schools.where((s) => s.id == _mySchoolId);
    return found.isNotEmpty ? found.first : null;
  }

  /// 1-based national rank of the user's selected school, or null if not set.
  int? get mySchoolRank {
    if (_mySchoolId == null) return null;
    final ranked = rankedSchools;
    final idx = ranked.indexWhere((s) => s.id == _mySchoolId);
    return idx >= 0 ? idx + 1 : null;
  }

  /// Points needed to overtake the school directly above [mySchool].
  int? get pointsToNextRank {
    final rank = mySchoolRank;
    if (rank == null || rank <= 1) return null;
    final ranked = rankedSchools;
    final above = ranked[rank - 2];
    final mine = ranked[rank - 1];
    return max(1, (above.score - mine.score) + 1);
  }

  GrimCharacter? get featuredCharacter {
    if (_characters.isEmpty) return null;
    if (_favoriteId != null) {
      final found = _characters.where((c) => c.id == _favoriteId);
      if (found.isNotEmpty) return found.first;
    }
    return _characters.first;
  }

  int get totalWins => _characters.fold(0, (sum, c) => sum + c.wins);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final rawList = _prefs!.getString(_keyCharacters);
    if (rawList != null) {
      try {
        final decoded = jsonDecode(rawList) as List<dynamic>;
        _characters = decoded
            .map((e) => GrimCharacter.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _characters = [];
      }
    }

    final rawSchools = _prefs!.getString(_keySchools);
    if (rawSchools != null) {
      try {
        final decoded = jsonDecode(rawSchools) as List<dynamic>;
        _schools = decoded
            .map((e) => SchoolEntry.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _schools = SchoolEntry.defaultSchools();
      }
    }
    _mySchoolId = _prefs!.getString(_keyMySchoolId);

    _tickets = _prefs!.getInt(_keyTickets) ?? 5;
    _favoriteId = _prefs!.getString(_keyFavoriteId);
    _redeemedCodes = _prefs!.getStringList(_keyRedeemedCodes) ?? [];
    _geminiApiKey = _prefs!.getString(_keyGeminiApiKey) ?? '';
    _firebaseProjectId = _prefs!.getString(_keyFirebaseProjectId) ?? '';

    final savedInvite = _prefs!.getString(_keyMyInviteCode);
    if (savedInvite != null && savedInvite.isNotEmpty) {
      _myInviteCode = savedInvite;
    } else {
      _myInviteCode = _generateInviteCode();
      await _prefs!.setString(_keyMyInviteCode, _myInviteCode);
    }

    await _checkDailyRefillAndMissions();
    _attendanceStreak = _prefs!.getInt(_keyAttendanceStreak) ?? 0;
    _lastAttendanceDate = _prefs!.getString(_keyLastAttendanceDate);
    final savedRewardDate = _prefs!.getString(_keyRewardViewDate);
    _rewardViewsToday = savedRewardDate == _todayKey
        ? (_prefs!.getInt(_keyRewardViewsToday) ?? 0)
        : 0;
    _blockedSchoolIds = _prefs!.getStringList(_keyBlockedSchoolIds) ?? [];
    _reportedItems = _prefs!.getStringList(_keyReportedItems) ?? [];
    _initialized = true;
    notifyListeners();
  }

  Future<void> _checkDailyRefillAndMissions() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final lastRefill = _prefs?.getString(_keyLastRefillDate);
    if (lastRefill != today) {
      if (_tickets < 3) {
        _tickets = 3;
      }
      await _prefs?.setString(_keyLastRefillDate, today);
      await _prefs?.setInt(_keyTickets, _tickets);
    }

    final savedMissionDate = _prefs?.getString(_keyMissionDate);
    if (savedMissionDate != today) {
      _missions = DailyMission.freshList();
      _allClearClaimed = false;
      await _prefs?.setString(_keyMissionDate, today);
      await _persistMissions();
    } else {
      final rawMissions = _prefs?.getString(_keyMissions);
      if (rawMissions != null) {
        try {
          final decoded = jsonDecode(rawMissions) as List<dynamic>;
          _missions = decoded
              .map((e) => DailyMission.fromJson(e as Map<String, dynamic>))
              .toList();
        } catch (_) {
          _missions = DailyMission.freshList();
        }
      }
      _allClearClaimed = _prefs?.getBool(_keyAllClearClaimed) ?? false;
    }
  }

  Future<void> selectSchool(String schoolId) async {
    _mySchoolId = schoolId;
    await _prefs?.setString(_keyMySchoolId, schoolId);
    notifyListeners();
  }

  /// Registers a custom kindergarten/elementary/middle school and joins it.
  Future<SchoolEntry> registerAndJoinSchool({
    required String name,
    required String region,
    required SchoolLevel level,
  }) async {
    final trimmed = name.trim();
    final existing = _schools.where(
      (s) => s.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (existing.isNotEmpty) {
      await selectSchool(existing.first.id);
      return existing.first;
    }

    final created = SchoolEntry(
      id: 'sch_custom_${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed,
      region: region.trim().isEmpty ? '우리 동네' : region.trim(),
      level: level,
      score: 100, // Welcome bonus score for newly founded schools!
      memberCount: 1,
    );
    _schools = [..._schools, created];
    _mySchoolId = created.id;
    await _persistSchools();
    await _prefs?.setString(_keyMySchoolId, created.id);
    if (hasFirebaseProject) {
      FirebaseRankingService.upsertSchool(_firebaseProjectId, created);
    }
    notifyListeners();
    return created;
  }

  Future<void> addSchoolPoints(int points) async {
    if (_mySchoolId == null || points <= 0) return;
    SchoolEntry? updatedSchool;
    _schools = _schools.map((s) {
      if (s.id != _mySchoolId) return s;
      updatedSchool = s.copyWith(score: s.score + points);
      return updatedSchool!;
    }).toList();
    await _persistSchools();
    if (hasFirebaseProject && updatedSchool != null) {
      FirebaseRankingService.upsertSchool(_firebaseProjectId, updatedSchool!);
    }
    notifyListeners();
  }

  /// Fetches live leaderboard from Cloud Firestore when [firebaseProjectId] is set,
  /// merging with local schools by taking the higher score.
  Future<bool> syncSchoolLeaderboard() async {
    if (!hasFirebaseProject) return false;
    _syncingSchools = true;
    notifyListeners();
    try {
      final remote =
          await FirebaseRankingService.fetchLeaderboard(_firebaseProjectId);
      if (remote == null) return false;
      final merged = <String, SchoolEntry>{
        for (final s in _schools) s.id: s,
      };
      for (final r in remote) {
        final existing = merged[r.id];
        if (existing == null || r.score >= existing.score) {
          merged[r.id] = r;
        }
      }
      _schools = merged.values.toList();
      await _persistSchools();
      return true;
    } finally {
      _syncingSchools = false;
      notifyListeners();
    }
  }

  Future<void> _recordMissionProgress(MissionType type) async {
    bool changed = false;
    _missions = _missions.map((m) {
      if (m.type != type || m.isCompleted) return m;
      changed = true;
      return m.copyWith(progress: min(m.target, m.progress + 1));
    }).toList();
    if (changed) {
      await _persistMissions();
      notifyListeners();
    }
  }

  Future<bool> claimMissionReward(MissionType type) async {
    final idx = _missions.indexWhere((m) => m.type == type);
    if (idx < 0 || !_missions[idx].canClaim) return false;

    final mission = _missions[idx];
    _missions[idx] = mission.copyWith(claimed: true);
    _tickets += mission.type.rewardTickets;
    await _prefs?.setInt(_keyTickets, _tickets);
    await _persistMissions();
    await addSchoolPoints(mission.type.schoolPoints);
    notifyListeners();
    return true;
  }

  Future<bool> claimAllClearBonus() async {
    if (!canClaimAllClear) return false;
    _allClearClaimed = true;
    _tickets += 3;
    await _prefs?.setInt(_keyTickets, _tickets);
    await _persistMissions();
    await addSchoolPoints(60);
    notifyListeners();
    return true;
  }

  Future<void> recordShareAction() async {
    await _recordMissionProgress(MissionType.shareCard);
    await addSchoolPoints(25);
  }

  Future<bool> consumeTicket() async {
    if (_tickets <= 0) return false;
    _tickets--;
    await _prefs?.setInt(_keyTickets, _tickets);
    notifyListeners();
    return true;
  }

  Future<void> grantBonusTickets(int amount) async {
    _tickets += amount;
    await _prefs?.setInt(_keyTickets, _tickets);
    notifyListeners();
  }

  /// Claims today's 7-day attendance reward. Returns the claimed [AttendanceReward]
  /// or `null` if already checked in today.
  Future<AttendanceReward?> claimDailyAttendance() async {
    if (hasCheckedInToday) return null;
    final reward = nextAttendanceReward;
    _attendanceStreak = nextAttendanceDay;
    _lastAttendanceDate = _todayKey;
    _tickets += reward.tickets;
    await _prefs?.setInt(_keyAttendanceStreak, _attendanceStreak);
    await _prefs?.setString(_keyLastAttendanceDate, _todayKey);
    await _prefs?.setInt(_keyTickets, _tickets);
    await addSchoolPoints(reward.schoolPoints);
    notifyListeners();
    return reward;
  }

  /// Grants rewarded-ad tickets (up to [RewardedAdService.dailyLimit] per day).
  Future<bool> claimRewardedAdTickets() async {
    if (remainingRewardViews <= 0) return false;
    _rewardViewsToday++;
    _tickets += RewardedAdService.rewardTicketsPerView;
    await _prefs?.setString(_keyRewardViewDate, _todayKey);
    await _prefs?.setInt(_keyRewardViewsToday, _rewardViewsToday);
    await _prefs?.setInt(_keyTickets, _tickets);
    notifyListeners();
    return true;
  }

  /// Viral invite reward: enter any valid friend code (`GRIM...` or `WELCOME`)
  /// to receive +5 summon tickets.
  Future<String?> redeemInviteCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.length < 4) return '초대 코드가 너무 짧아요!';
    if (code == _myInviteCode) return '내 초대 코드는 친구에게 공유해 주세요!';
    if (_redeemedCodes.contains(code)) return '이미 사용한 초대 코드예요!';

    _redeemedCodes.add(code);
    _tickets += 5;
    await _prefs?.setStringList(_keyRedeemedCodes, _redeemedCodes);
    await _prefs?.setInt(_keyTickets, _tickets);
    notifyListeners();
    return null; // success
  }

  Future<void> addCharacter(GrimCharacter character) async {
    _characters = [character, ..._characters];
    _favoriteId ??= character.id;
    await _persistCharacters();
    await _prefs?.setString(_keyFavoriteId, _favoriteId!);
    await _recordMissionProgress(MissionType.summon);
    await addSchoolPoints(30);
    notifyListeners();
  }

  Future<void> setFeatured(String characterId) async {
    _favoriteId = characterId;
    await _prefs?.setString(_keyFavoriteId, characterId);
    notifyListeners();
  }

  /// Adds [expDelta] to [characterId]. Returns `true` if the character evolved!
  Future<bool> grantCharacterExp(String characterId, int expDelta) async {
    bool evolved = false;
    _characters = _characters.map((c) {
      if (c.id != characterId) return c;
      final next = c.copyWith(exp: c.exp + expDelta);
      if (next.evolutionStage > c.evolutionStage) {
        evolved = true;
      }
      return next;
    }).toList();
    await _persistCharacters();
    notifyListeners();
    return evolved;
  }

  /// Records battle outcome, grants EXP (+60 win / +25 loss), and awards school points.
  /// Returns `true` if the character evolved from this battle!
  Future<bool> recordBattleOutcome(String characterId, bool won) async {
    bool evolved = false;
    final expGain = won ? 60 : 25;
    _characters = _characters.map((c) {
      if (c.id != characterId) return c;
      final next = c.copyWith(
        wins: won ? c.wins + 1 : c.wins,
        losses: won ? c.losses : c.losses + 1,
        exp: c.exp + expGain,
      );
      if (next.evolutionStage > c.evolutionStage) {
        evolved = true;
      }
      return next;
    }).toList();
    await _persistCharacters();
    if (won) {
      await _recordMissionProgress(MissionType.battleWin);
      await addSchoolPoints(50);
    } else {
      await addSchoolPoints(15);
    }
    notifyListeners();
    return evolved;
  }

  Future<void> deleteCharacter(String characterId) async {
    _characters = _characters.where((c) => c.id != characterId).toList();
    if (_favoriteId == characterId) {
      _favoriteId = _characters.isNotEmpty ? _characters.first.id : null;
    }
    await _persistCharacters();
    notifyListeners();
  }

  Future<void> setGeminiApiKey(String key) async {
    _geminiApiKey = key.trim();
    await _prefs?.setString(_keyGeminiApiKey, _geminiApiKey);
    notifyListeners();
  }

  Future<void> setFirebaseProjectId(String projectId) async {
    _firebaseProjectId = projectId.trim();
    await _prefs?.setString(_keyFirebaseProjectId, _firebaseProjectId);
    notifyListeners();
    if (hasFirebaseProject) {
      await syncSchoolLeaderboard();
    }
  }

  /// Blocks/hides a school entry immediately from the user's leaderboard view.
  Future<void> blockSchool(String schoolId) async {
    if (!_blockedSchoolIds.contains(schoolId)) {
      _blockedSchoolIds = [..._blockedSchoolIds, schoolId];
      if (_mySchoolId == schoolId) {
        _mySchoolId = null;
        await _prefs?.remove(_keyMySchoolId);
      }
      await _prefs?.setStringList(_keyBlockedSchoolIds, _blockedSchoolIds);
      notifyListeners();
    }
  }

  Future<void> clearBlockedSchools() async {
    _blockedSchoolIds = [];
    await _prefs?.setStringList(_keyBlockedSchoolIds, _blockedSchoolIds);
    notifyListeners();
  }

  /// Records a user content report locally for moderation auditing.
  Future<void> reportContent({
    required String targetId,
    required String targetType,
    required String reason,
  }) async {
    final entry =
        '${DateTime.now().toIso8601String()}|$targetType|$targetId|$reason';
    _reportedItems = [..._reportedItems, entry];
    await _prefs?.setStringList(_keyReportedItems, _reportedItems);
    notifyListeners();
  }

  Future<void> _persistCharacters() async {
    final encoded = jsonEncode(_characters.map((c) => c.toJson()).toList());
    await _prefs?.setString(_keyCharacters, encoded);
  }

  Future<void> _persistSchools() async {
    final encoded = jsonEncode(_schools.map((s) => s.toJson()).toList());
    await _prefs?.setString(_keySchools, encoded);
  }

  Future<void> _persistMissions() async {
    final encoded = jsonEncode(_missions.map((m) => m.toJson()).toList());
    await _prefs?.setString(_keyMissions, encoded);
    await _prefs?.setBool(_keyAllClearClaimed, _allClearClaimed);
  }

  static String _generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random();
    final suffix =
        List.generate(4, (_) => chars[rng.nextInt(chars.length)]).join();
    return 'GRIM$suffix';
  }
}
