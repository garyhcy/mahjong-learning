import 'dart:math';
import 'fake_players.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'otp_service.dart';

class FirebaseService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Auth
  static User? get currentUser => _auth.currentUser;
  static String? get authenticatedUid {
    try {
      return _auth.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }
  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  static Future<String> signUp(String email, String password) async {
    await _auth.createUserWithEmailAndPassword(email: email, password: password);
    final code = await OtpService.generateAndStore(email);
    return code;
  }

  static Future<String> resendOtp(String email) async {
    return OtpService.resend(email);
  }

  static Future<OtpResult> verifyOtp(String email, String code) async {
    return OtpService.verify(email, code);
  }

  static Future<void> reloadUser() async {
    await _auth.currentUser?.reload();
  }

  static bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;

  static Future<UserCredential> signIn(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  static Future<UserCredential> signInWithGoogle() async {
    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
    final GoogleSignInAuthentication? googleAuth = await googleUser?.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth?.accessToken,
      idToken: googleAuth?.idToken,
    );
    return await _auth.signInWithCredential(credential);
  }

  static Future<UserCredential> signInWithApple() async {
    final appleCredential = await SignInWithApple.getAppleIDCredential(
      scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
    );
    final oauthCredential = OAuthProvider('apple.com').credential(
      idToken: appleCredential.identityToken,
      accessToken: appleCredential.authorizationCode,
    );
    return await _auth.signInWithCredential(oauthCredential);
  }

  static final RegExp _playerIdPattern = RegExp(r'^LD\d{4}$');
  static final Map<String, String> _claimedPlayerIdCache = {};

  static void clearSessionCache() {
    _claimedPlayerIdCache.clear();
  }

  static Future<void> signOut() async {
    clearSessionCache();
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  // ── Player ID ──
  static String generatePlayerId() {
    const chars = '0123456789';
    final random = Random();
    final code = List.generate(4, (_) => chars[random.nextInt(chars.length)]).join();
    return 'LD$code';
  }

  static Future<void> savePlayerId(String uid, String playerId) async {
    final candidate = playerId.trim().toUpperCase();
    if (!_playerIdPattern.hasMatch(candidate)) return;

    final userRef = _firestore.collection('users').doc(uid);
    final pubRef = _firestore.collection('public_profiles').doc(uid);
    final userSnap = await userRef.get();
    final pubSnap = await pubRef.get();
    final existingPid = pubSnap.data()?['playerId'] as String?;
    if (existingPid != null && _playerIdPattern.hasMatch(existingPid)) {
      final existingIdSnap = await _firestore.collection('player_ids').doc(existingPid).get();
      if (existingIdSnap.exists && existingIdSnap.data()?['uid'] == uid) {
        _claimedPlayerIdCache[uid] = existingPid;
        return;
      }
    }

    final idRef = _firestore.collection('player_ids').doc(candidate);
    final idSnap = await idRef.get();
    if (idSnap.exists && idSnap.data()?['uid'] != uid) return;

    final cleanUser = _filterAllowedUserFields(userSnap.data());
    cleanUser['playerId'] = candidate;
    cleanUser['updatedAt'] = FieldValue.serverTimestamp();

    final batch = _firestore.batch();
    batch.set(userRef, cleanUser);
    if (pubSnap.exists) {
      batch.update(pubRef, {
        'playerId': candidate,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      batch.set(pubRef, {
        'uid': uid,
        'nickname': 'Player',
        'avatarEmoji': '🐼',
        'avatarId': 'happy',
        'xp': 0,
        'streak': 0,
        'region': 'HK',
        'playerId': candidate,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    if (!idSnap.exists) {
      batch.set(idRef, {
        'uid': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    _claimedPlayerIdCache[uid] = candidate;
  }

  static Future<String?> getPlayerId(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    return doc.data()?['playerId'] as String?;
  }

  static Future<Map<String, dynamic>?> getUserByPlayerId(String playerId) async {
    final normalized = playerId.trim().toUpperCase();
    if (!_playerIdPattern.hasMatch(normalized)) return null;

    final idDoc = await _firestore.collection('player_ids').doc(normalized).get();
    final targetUid = idDoc.data()?['uid'] as String?;
    if (targetUid == null || targetUid.isEmpty) return null;

    final profileDoc = await _firestore.collection('public_profiles').doc(targetUid).get();
    if (!profileDoc.exists || profileDoc.data() == null) return null;
    return {'uid': targetUid, ...profileDoc.data()!};
  }

  // ── Region ──
  /// 地區 leaderboard 所支援的固定地區列表。
  /// 假玩家採本地合併（generateLocalFakePlayers），不寫 Firestore，
  /// leaderboard 查詢時與真實用戶在客戶端合併顯示。
  static const List<String> kSupportedRegions = [
    // Asia
    'HK', 'TW', 'CN', 'SG', 'MY', 'MO', 'JP', 'KR', 'TH', 'VN', 'ID', 'PH', 'IN',
    // North America
    'US', 'CA', 'MX',
    // Europe
    'GB', 'IE', 'DE', 'FR', 'IT', 'ES', 'NL', 'BE', 'SE', 'NO', 'DK', 'FI',
    'CH', 'AT', 'PT', 'PL', 'CZ', 'GR',
    // Oceania
    'AU', 'NZ',
    // South America
    'BR', 'AR',
  ];

  /// 地區代碼 -> 顯示名稱（App UI 全英文）。未知代碼 fallback 原值。
  static const Map<String, String> _regionNames = {
    'HK': 'Hong Kong',
    'TW': 'Taiwan',
    'CN': 'Mainland China',
    'SG': 'Singapore',
    'MY': 'Malaysia',
    'MO': 'Macau',
    'JP': 'Japan',
    'KR': 'South Korea',
    'TH': 'Thailand',
    'VN': 'Vietnam',
    'ID': 'Indonesia',
    'PH': 'Philippines',
    'IN': 'India',
    'US': 'United States',
    'CA': 'Canada',
    'MX': 'Mexico',
    'GB': 'United Kingdom',
    'IE': 'Ireland',
    'DE': 'Germany',
    'FR': 'France',
    'IT': 'Italy',
    'ES': 'Spain',
    'NL': 'Netherlands',
    'BE': 'Belgium',
    'SE': 'Sweden',
    'NO': 'Norway',
    'DK': 'Denmark',
    'FI': 'Finland',
    'CH': 'Switzerland',
    'AT': 'Austria',
    'PT': 'Portugal',
    'PL': 'Poland',
    'CZ': 'Czech Republic',
    'GR': 'Greece',
    'AU': 'Australia',
    'NZ': 'New Zealand',
    'BR': 'Brazil',
    'AR': 'Argentina',
  };

  static String getRegionDisplayName(String code) {
    return _regionNames[code] ?? code;
  }

  static Future<void> saveRegion(String uid, String region) async {
    if (!kSupportedRegions.contains(region)) return;
    final userRef = _firestore.collection('users').doc(uid);
    final pubRef = _firestore.collection('public_profiles').doc(uid);
    final userSnap = await userRef.get();
    final pubSnap = await pubRef.get();

    final cleanUser = _filterAllowedUserFields(userSnap.data());
    final existingUserPid = cleanUser['playerId'] as String?;
    if (existingUserPid != null) {
      if (!_playerIdPattern.hasMatch(existingUserPid)) {
        cleanUser.remove('playerId');
      } else {
        final idSnap = await _firestore.collection('player_ids').doc(existingUserPid).get();
        if (!idSnap.exists || idSnap.data()?['uid'] != uid) {
          cleanUser.remove('playerId');
        }
      }
    }
    cleanUser['region'] = region;
    cleanUser['updatedAt'] = FieldValue.serverTimestamp();

    final batch = _firestore.batch();
    batch.set(userRef, cleanUser);
    if (pubSnap.exists) {
      batch.update(pubRef, {
        'region': region,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  // ── Friend System ──
  static Future<void> sendFriendRequest(String fromUid, String toPlayerId) async {
    final target = await getUserByPlayerId(toPlayerId);
    if (target == null) throw Exception('player_not_found');
    final targetUid = target['uid'] as String;
    if (targetUid == fromUid) throw Exception('cannot_add_self');

    final existing = await _firestore
        .collection('friend_requests')
        .where('from', isEqualTo: fromUid)
        .where('to', isEqualTo: targetUid)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) throw Exception('request_already_sent');

    final reverse = await _firestore
        .collection('friend_requests')
        .where('from', isEqualTo: targetUid)
        .where('to', isEqualTo: fromUid)
        .where('status', isEqualTo: 'pending')
        .limit(1)
        .get();
    if (reverse.docs.isNotEmpty) throw Exception('request_already_sent');

    final requestId = '${fromUid}_$targetUid';
    await _firestore.collection('friend_requests').doc(requestId).set({
      'from': fromUid,
      'to': targetUid,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> acceptFriendRequest(String requestId) async {
    final req = await _firestore.collection('friend_requests').doc(requestId).get();
    if (!req.exists) throw Exception('request_not_found');
    final data = req.data()!;
    final fromUid = data['from'] as String;
    final toUid = data['to'] as String;

    final batch = _firestore.batch();
    batch.set(_firestore.collection('users').doc(fromUid).collection('friends').doc(toUid), {
      'friendUid': toUid,
      'requestId': requestId,
      'addedAt': FieldValue.serverTimestamp(),
    });
    batch.set(_firestore.collection('users').doc(toUid).collection('friends').doc(fromUid), {
      'friendUid': fromUid,
      'requestId': requestId,
      'addedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_firestore.collection('friend_requests').doc(requestId), {'status': 'accepted'});
    await batch.commit();
  }

  static Future<void> rejectFriendRequest(String requestId) async {
    await _firestore.collection('friend_requests').doc(requestId).update({'status': 'rejected'});
  }

  static Stream<QuerySnapshot> getFriendRequests(String uid) {
    return _firestore
        .collection('friend_requests')
        .where('to', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .limit(50)
        .snapshots();
  }

  static Stream<QuerySnapshot> getFriends(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('friends')
        .limit(100)
        .snapshots();
  }

  static Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    final doc = await _firestore.collection('public_profiles').doc(uid).get();
    return doc.data();
  }

  // ── Leaderboard (strictly non-PII public_profiles collection) ──
  static Stream<QuerySnapshot> getLeaderboard() {
    return _firestore.collection('public_profiles').orderBy('xp', descending: true).limit(20).snapshots();
  }

  static Stream<QuerySnapshot> getRegionLeaderboard(String region) {
    return _firestore
        .collection('public_profiles')
        .where('region', isEqualTo: region)
        .orderBy('xp', descending: true)
        .limit(30)
        .snapshots();
  }

  /// 純本地生成假玩家資料（不寫 Firestore）。
  ///
  /// 每個 region 以 deterministic seed 產生 [count] 名假玩家，
  /// 名字與 XP 每區不同；XP 範圍 400–1200；過濾不雅字詞與
  /// 與真實玩家重複的名字。回傳已按 XP 降序排序的清單。
  ///
  /// 同一 region 每次呼叫結果相同（deterministic），不會跳動。
  /// 實作已抽至 [FakePlayers]；此處保留 thin wrapper 維持向後相容。
  static List<Map<String, dynamic>> generateLocalFakePlayers(
    String region, {
    int count = 6,
    List<String> realNicknames = const [],
  }) {
    return FakePlayers.generateLocalFakePlayers(
      region,
      count: count,
      realNicknames: realNicknames,
    );
  }

  static const _allowedPracticeModes = <String>{
    'tile_recognition',
    'tile_matching',
    'sequence_sorting',
    'rules_quiz',
    'speed_challenge',
  };

  static const _allowedAchievements = <String>{
    'first_lesson', 'early_bird', 'streak_3', 'streak_7', 'perfect_quiz',
    'five_lessons', 'first_stage', 'quick_learner', 'comeback', 'night_owl',
    'streak_14', 'streak_30', 'ten_lessons', 'twenty_lessons', 'all_stages',
    'social_3', 'social_10', 'first_match', 'match_5', 'match_win',
    'speed_demon', 'explorer', 'gold_league', 'diamond_league',
  };

  static String _sanitizeString(
    Object? raw, {
    required String fallback,
    required int maxLength,
  }) {
    final s = (raw is String ? raw.trim() : '');
    if (s.isEmpty) return fallback;
    return s.length > maxLength ? s.substring(0, maxLength) : s;
  }

  static int _clampInt(Object? raw, int minVal, int maxVal) {
    final n = raw is num ? raw.toInt() : 0;
    return n.clamp(minVal, maxVal);
  }

  // Save/Load Progress (private users/{uid} + public_profiles/{uid} + player_ids/{playerId})
  static Future<String?> saveProgress(Map<String, dynamic> data) async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final uid = user.uid;

    final nickname = _sanitizeString(data['nickname'], fallback: 'Player', maxLength: 32);
    final avatarEmoji = _sanitizeString(data['avatarEmoji'], fallback: '🐼', maxLength: 16);
    final avatarId = _sanitizeString(data['avatarId'], fallback: 'happy', maxLength: 32);
    final xp = _clampInt(data['xp'], 0, 1000000);
    final streak = _clampInt(data['streak'], 0, 10000);
    final rawRegion = data['region'] as String?;
    final region = (rawRegion != null && kSupportedRegions.contains(rawRegion)) ? rawRegion : 'HK';
    final currentStageId = _sanitizeString(data['currentStageId'], fallback: 'stage1', maxLength: 32);
    final rawLevel = data['userLevel'] as String?;
    final userLevel = (rawLevel == 'Novice' || rawLevel == 'Amateur' || rawLevel == 'Expert')
        ? rawLevel!
        : 'Novice';

    final rawAchievements = (data['achievements'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .where(_allowedAchievements.contains)
        .toSet()
        .take(24)
        .toList();
    final rawTimestamps = (data['lessonCompletionTimestamps'] as List<dynamic>? ?? const [])
        .whereType<num>()
        .map((e) => e.toInt())
        .toList();
    final timestamps = rawTimestamps.length > 100
        ? rawTimestamps.sublist(rawTimestamps.length - 100)
        : rawTimestamps;
    final rawModes = (data['practiceModesCompleted'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .where(_allowedPracticeModes.contains)
        .toSet()
        .take(5)
        .toList();

    final completedStages = _sanitizeCompletedStages(data['completedStages']);
    final lessonCompleted = <String, bool>{};
    if (data['lessonCompleted'] is Map) {
      for (final entry in (data['lessonCompleted'] as Map).entries.take(200)) {
        lessonCompleted[entry.key.toString()] = entry.value == true;
      }
    }
    final lessonBestAccuracy = <String, int>{};
    if (data['lessonBestAccuracy'] is Map) {
      for (final entry in (data['lessonBestAccuracy'] as Map).entries.take(200)) {
        if (entry.value is num) {
          lessonBestAccuracy[entry.key.toString()] = (entry.value as num).toInt().clamp(0, 100);
        }
      }
    }

    final userRef = _firestore.collection('users').doc(uid);
    final pubRef = _firestore.collection('public_profiles').doc(uid);

    String? claimedPid = _claimedPlayerIdCache[uid];
    if (claimedPid == null) {
      final pubSnap = await pubRef.get();
      final existingPid = pubSnap.data()?['playerId'] as String?;
      if (existingPid != null && _playerIdPattern.hasMatch(existingPid)) {
        final idSnap = await _firestore.collection('player_ids').doc(existingPid).get();
        if (idSnap.exists && idSnap.data()?['uid'] == uid) {
          claimedPid = existingPid;
          _claimedPlayerIdCache[uid] = existingPid;
        }
      }
    }

    Map<String, dynamic> buildPrivatePayload(String? pid) => {
          'xp': xp,
          'streak': streak,
          'region': region,
          'currentStageId': currentStageId,
          'completedStages': completedStages,
          'completedLessons': _clampInt(data['completedLessons'], 0, 500),
          'lessonCompleted': lessonCompleted,
          'lessonBestAccuracy': lessonBestAccuracy,
          'achievements': rawAchievements,
          'dailyXpEarned': _clampInt(data['dailyXpEarned'], 0, 10000),
          'nickname': nickname,
          'avatarEmoji': avatarEmoji,
          'avatarId': avatarId,
          'userLevel': userLevel,
          if (pid != null) 'playerId': pid,
          'lessonCompletionTimestamps': timestamps,
          'practiceModesCompleted': rawModes,
          'speedChallengeWins': _clampInt(data['speedChallengeWins'], 0, 10000),
          'lastInactiveDays': _clampInt(data['lastInactiveDays'], 0, 10000),
          'updatedAt': FieldValue.serverTimestamp(),
        };

    Map<String, dynamic> buildPublicPayload(String? pid) => {
          'uid': uid,
          'nickname': nickname,
          'avatarEmoji': avatarEmoji,
          'avatarId': avatarId,
          'xp': xp,
          'streak': streak,
          'region': region,
          'playerId': pid,
          'updatedAt': FieldValue.serverTimestamp(),
        };

    if (claimedPid != null) {
      // Full overwrite on userRef strips any deprecated pre-migration fields
      // (such as legacy `email`) so strict hasOnly rules always succeed.
      final batch = _firestore.batch();
      batch.set(userRef, buildPrivatePayload(claimedPid));
      batch.set(pubRef, buildPublicPayload(claimedPid));
      await batch.commit();
      return claimedPid;
    }

    final requestedPid = (data['playerId'] as String?)?.trim().toUpperCase();
    for (int attempt = 0; attempt < 5; attempt++) {
      final candidate = (attempt == 0 && requestedPid != null && _playerIdPattern.hasMatch(requestedPid))
          ? requestedPid
          : generatePlayerId();
      final idRef = _firestore.collection('player_ids').doc(candidate);
      final idSnap = await idRef.get();
      if (idSnap.exists && idSnap.data()?['uid'] != uid) continue;

      try {
        final batch = _firestore.batch();
        batch.set(userRef, buildPrivatePayload(candidate));
        batch.set(pubRef, buildPublicPayload(candidate));
        if (!idSnap.exists) {
          batch.set(idRef, {
            'uid': uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
        await batch.commit();
        _claimedPlayerIdCache[uid] = candidate;
        return candidate;
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied') continue;
        rethrow;
      }
    }

    // Fallback: write progress without claiming a playerId if all retries collided.
    final batch = _firestore.batch();
    batch.set(userRef, buildPrivatePayload(null));
    batch.set(pubRef, buildPublicPayload(null));
    await batch.commit();
    return null;
  }

  static Future<Map<String, dynamic>?> loadProgress() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final doc = await _firestore.collection('users').doc(user.uid).get();
    return doc.data();
  }

  /// Atomically snapshots and deletes the signed-in user's private document,
  /// public profile, and reserved player ID before calling [User.delete].
  static Future<Map<String, dynamic>> snapshotAndDeleteUserData(String uid) async {
    final userRef = _firestore.collection('users').doc(uid);
    final pubRef = _firestore.collection('public_profiles').doc(uid);
    final userSnap = await userRef.get();
    final pubSnap = await pubRef.get();
    final userDoc = userSnap.data();
    final pubDoc = pubSnap.data();

    final pid = (pubDoc?['playerId'] as String?) ?? (userDoc?['playerId'] as String?);
    final hasValidPid = pid != null && _playerIdPattern.hasMatch(pid);
    bool hadPlayerIdDoc = false;

    final batch = _firestore.batch();
    if (userSnap.exists) batch.delete(userRef);
    if (pubSnap.exists) batch.delete(pubRef);
    if (hasValidPid) {
      final idRef = _firestore.collection('player_ids').doc(pid);
      final idSnap = await idRef.get();
      if (idSnap.exists && idSnap.data()?['uid'] == uid) {
        hadPlayerIdDoc = true;
        batch.delete(idRef);
      }
    }
    await batch.commit();
    _claimedPlayerIdCache.remove(uid);

    return {
      'userDoc': userDoc,
      'pubDoc': pubDoc,
      'playerId': hadPlayerIdDoc ? pid : null,
    };
  }

  static const _allowedStageKeys = <String>{
    'stage1', 'stage2', 'stage3', 'stage4', 'stage5',
    'stage6', 'stage7', 'stage8', 'stage9', 'stage10',
    'stage11', 'stage12', 'stage13', 'stage14', 'stage15',
  };

  static Map<String, Map<String, dynamic>> _sanitizeCompletedStages(Object? raw) {
    final out = <String, Map<String, dynamic>>{};
    if (raw is! Map) return out;
    for (final entry in raw.entries) {
      final key = entry.key.toString();
      if (!_allowedStageKeys.contains(key)) continue;
      final val = entry.value;
      if (val is! Map) continue;
      out[key] = {
        'completedLessons': _clampInt(val['completedLessons'], 0, 50),
        'lessonCount': _clampInt(val['lessonCount'], 0, 50),
        'isUnlocked': val['isUnlocked'] == true,
      };
    }
    return out;
  }

  static const _allowedUserKeys = <String>{
    'xp', 'streak', 'region', 'currentStageId', 'completedStages',
    'completedLessons', 'lessonCompleted', 'lessonBestAccuracy',
    'achievements', 'dailyXpEarned', 'nickname', 'avatarEmoji',
    'avatarId', 'userLevel', 'playerId', 'lessonCompletionTimestamps',
    'practiceModesCompleted', 'speedChallengeWins', 'lastInactiveDays',
  };

  static const _allowedPublicKeys = <String>{
    'uid', 'nickname', 'avatarEmoji', 'avatarId',
    'xp', 'streak', 'region', 'playerId',
  };

  static Map<String, dynamic> _filterAllowedUserFields(Map<String, dynamic>? raw) {
    if (raw == null) return <String, dynamic>{};
    final out = <String, dynamic>{};
    for (final e in raw.entries) {
      if (!_allowedUserKeys.contains(e.key)) continue;
      switch (e.key) {
        case 'completedStages':
          out[e.key] = _sanitizeCompletedStages(e.value);
          break;
        case 'achievements':
          if (e.value is List) {
            out[e.key] = (e.value as List)
                .map((x) => x.toString())
                .where(_allowedAchievements.contains)
                .toSet()
                .take(24)
                .toList();
          }
          break;
        case 'practiceModesCompleted':
          if (e.value is List) {
            out[e.key] = (e.value as List)
                .map((x) => x.toString())
                .where(_allowedPracticeModes.contains)
                .toSet()
                .take(5)
                .toList();
          }
          break;
        default:
          out[e.key] = e.value;
      }
    }
    return out;
  }

  /// Rolls back [snapshotAndDeleteUserData] if [User.delete] fails
  /// (e.g. `requires-recent-login`).
  static Future<void> restoreUserData(String uid, Map<String, dynamic> snapshot) async {
    final userDoc = snapshot['userDoc'] as Map<String, dynamic>?;
    final pubDoc = snapshot['pubDoc'] as Map<String, dynamic>?;
    final pid = snapshot['playerId'] as String?;

    final batch = _firestore.batch();
    if (userDoc != null) {
      final filteredUser = _filterAllowedUserFields(userDoc);
      if (pid == null) {
        filteredUser.remove('playerId');
      } else {
        filteredUser['playerId'] = pid;
      }
      filteredUser['updatedAt'] = FieldValue.serverTimestamp();
      batch.set(_firestore.collection('users').doc(uid), filteredUser);
    }
    if (pubDoc != null) {
      final filteredPub = <String, dynamic>{
        for (final e in pubDoc.entries)
          if (_allowedPublicKeys.contains(e.key)) e.key: e.value,
        'uid': uid,
        'playerId': pid,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      batch.set(_firestore.collection('public_profiles').doc(uid), filteredPub);
    }
    if (pid != null && _playerIdPattern.hasMatch(pid)) {
      batch.set(_firestore.collection('player_ids').doc(pid), {
        'uid': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    if (pid != null) {
      _claimedPlayerIdCache[uid] = pid;
    }
  }
}