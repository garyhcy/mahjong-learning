import 'package:firebase_core/firebase_core.dart';

/// Checks whether Firebase Core has been initialized for cloud sync.
///
/// Actual authenticated user progress sync is handled exclusively via
/// [FirebaseService] on `users/{uid}` (private) and `public_profiles/{uid}`
/// (non-PII leaderboard discovery). Client-side writes to legacy
/// `users/{uid}/app/progress` and anonymous sign-in are intentionally removed.
class CloudSyncService {
  Future<bool> isAvailable() async {
    try {
      if (Firebase.apps.isEmpty) return false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
