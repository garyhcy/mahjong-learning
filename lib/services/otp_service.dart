import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// OTP verification service.
///
/// Client-direct Firestore `email_otps` writes are intentionally disabled for
/// security (Firestore rules deny all client access to `email_otps`). OTP state
/// is stored locally for demo/test UX, while real email verification uses
/// Firebase Auth's built-in [User.sendEmailVerification] (or a future server
/// Cloud Function via Admin SDK).
class OtpService {
  /// The most recently generated OTP (used by UI to display in demo/test mode).
  static String? lastGeneratedOtp;

  static String _generate() {
    final rnd = Random.secure();
    final code = List<int>.generate(
      6,
      (_) => rnd.nextInt(10),
    ).join();
    lastGeneratedOtp = code;
    return code;
  }

  /// Generate + store an OTP for [email]. Returns the OTP code.
  static Future<String> generateAndStore(String email) async {
    final code = _generate();
    final now = DateTime.now();
    final expiresAt = now.add(const Duration(minutes: 10));

    final sp = await SharedPreferences.getInstance();
    await sp.setString('otp_email', email);
    await sp.setString('otp_code', code);
    await sp.setInt('otp_generated_at', now.millisecondsSinceEpoch);
    await sp.setInt('otp_expires_at', expiresAt.millisecondsSinceEpoch);
    await sp.setInt('otp_attempts', 0);

    return code;
  }

  /// Verify the OTP entered by the user. Returns:
  /// - `OtpResult.success` on match
  /// - `OtpResult.expired` if past TTL
  /// - `OtpResult.invalid` if wrong code
  /// - `OtpResult.tooManyAttempts` after 5 wrong tries
  static Future<OtpResult> verify(String email, String code) async {
    final sp = await SharedPreferences.getInstance();
    final storedEmail = sp.getString('otp_email');
    final storedCode = sp.getString('otp_code');
    final expiresAt = sp.getInt('otp_expires_at');
    final attempts = sp.getInt('otp_attempts') ?? 0;

    if (storedEmail != email) {
      return OtpResult.invalid;
    }

    if (expiresAt != null &&
        DateTime.now().millisecondsSinceEpoch > expiresAt) {
      return OtpResult.expired;
    }

    if (attempts >= 5) {
      return OtpResult.tooManyAttempts;
    }

    if (storedCode != code) {
      await sp.setInt('otp_attempts', attempts + 1);
      return OtpResult.invalid;
    }

    // Success — mark verified locally and trigger Firebase Auth email verification.
    await sp.setBool('otp_verified_$email', true);
    try {
      await FirebaseAuth.instance.currentUser?.sendEmailVerification();
    } catch (_) {}

    return OtpResult.success;
  }

  /// Resend a fresh OTP for [email].
  static Future<String> resend(String email) async {
    return generateAndStore(email);
  }

  /// Clear stored OTP state (after successful registration or cancellation).
  static Future<void> clear() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove('otp_email');
    await sp.remove('otp_code');
    await sp.remove('otp_generated_at');
    await sp.remove('otp_expires_at');
    await sp.remove('otp_attempts');
    lastGeneratedOtp = null;
  }
}

enum OtpResult {
  success,
  invalid,
  expired,
  tooManyAttempts,
}
