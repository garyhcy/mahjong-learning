import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, kDebugMode, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../main.dart' show firebaseAvailable;
import '../services/analytics_service.dart';
import '../services/app_i18n.dart';
import '../services/firebase_service.dart';
import '../services/otp_service.dart';
import '../theme/ludi_theme.dart';
import '../widgets/mascot_widget.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  // OTP flow state
  bool _showOtpScreen = false;
  String? _pendingEmail;
  String? _demoOtpHint; // shown in demo mode for testing

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.screen('auth');
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();

      if (_isLogin) {
        // Sign in — no OTP required for login (per Gary's spec).
        await FirebaseService.signIn(email, password);
        AnalyticsService.instance.log('login', {'method': 'email'});
      } else {
        // Sign up — Firebase Auth immediately signs in the new account,
        // switching AuthGate away from AuthScreen. Guard mounted before setState.
        final code = await FirebaseService.signUp(email, password);
        if (!mounted) return;
        if (kDebugMode || kIsWeb) {
          _demoOtpHint = code;
        }
        setState(() {
          _pendingEmail = email;
          _showOtpScreen = true;
        });
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = _mapAuthError(e.code);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = AppI18n.t('auth.unexpected');
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _socialLogin(Future<void> Function() action) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await action();
      AnalyticsService.instance.log('login', {'method': 'social'});
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _errorMessage = _mapAuthError(e.code));
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = AppI18n.t('auth.socialFailed');
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() =>
      _socialLogin(() => FirebaseService.signInWithGoogle());

  Future<void> _signInWithApple() =>
      _socialLogin(() => FirebaseService.signInWithApple());

  String _mapAuthError(String code) {
    switch (code) {
      case 'user-not-found':
        return AppI18n.t('auth.noAccountFound');
      case 'wrong-password':
        return AppI18n.t('auth.wrongPassword');
      case 'invalid-email':
        return AppI18n.t('auth.validEmailFull');
      case 'user-disabled':
        return AppI18n.t('auth.accountDisabled');
      case 'email-already-in-use':
        return AppI18n.t('auth.emailInUse');
      case 'weak-password':
        return AppI18n.t('auth.weakPassword');
      default:
        return AppI18n.t('auth.authFailed');
    }
  }

  // ── OTP verification ──
  Future<void> _verifyOtp(String code) async {
    if (_pendingEmail == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final result = await FirebaseService.verifyOtp(_pendingEmail!, code);

      if (result == OtpResult.success) {
        AnalyticsService.instance.log('sign_up', {'method': 'email'});
        // Firebase mode: user is already created; auth state will switch.
        await OtpService.clear();
      } else if (mounted) {
        setState(() {
          switch (result) {
            case OtpResult.expired:
              _errorMessage = AppI18n.t('otp.expired');
              break;
            case OtpResult.tooManyAttempts:
              _errorMessage = AppI18n.t('otp.tooManyAttempts');
              break;
            default:
              _errorMessage = AppI18n.t('otp.incorrect');
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = AppI18n.t('otp.failed');
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _resendOtp() async {
    if (_pendingEmail == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final code = await FirebaseService.resendOtp(_pendingEmail!);
      if (mounted && (kDebugMode || kIsWeb)) {
        setState(() => _demoOtpHint = code);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppI18n.t(
                'otp.resent',
              ).replaceAll('{email}', _pendingEmail ?? ''),
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = AppI18n.t('otp.resendFailed');
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _backToForm() {
    setState(() {
      _showOtpScreen = false;
      _pendingEmail = null;
      _demoOtpHint = null;
      _errorMessage = null;
    });
  }

  Future<void> _toggleLanguage() async {
    final next = AppI18n.current == DisplayLang.zh
        ? DisplayLang.en
        : DisplayLang.zh;
    final langKey = next == DisplayLang.zh ? 'zh' : 'en';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_display_lang', langKey);
    AppI18n.set(next);
    AnalyticsService.instance.log('language_selected', {
      'language': langKey,
      'source': 'auth_toggle',
    });
    if (mounted) {
      setState(() {});
    }
  }

  Widget _buildLanguageToggle() {
    final isZh = AppI18n.current == DisplayLang.zh;
    final label = isZh ? 'EN' : '中文';
    return Semantics(
      button: true,
      label: AppI18n.t('settings.language'),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _toggleLanguage,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: LudiColors.ivoryElevated,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: LudiColors.warmBorder, width: 1.25),
              boxShadow: LudiShadows.soft,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.language_rounded,
                  size: 16,
                  color: LudiColors.jade,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: ludiFont(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: LudiColors.jadeDeep,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppI18n.languageNotifier,
      builder: (context, _, _) {
        if (_showOtpScreen) {
          return _buildOtpBody(context);
        }
        return _buildAuthBody(context);
      },
    );
  }

  Widget _buildAuthBody(BuildContext context) {
    return Scaffold(
      backgroundColor: LudiColors.ivoryCanvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Align(
                alignment: Alignment.centerRight,
                child: _buildLanguageToggle(),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const MascotWidget(
                            expression: MascotExpression.happy,
                            size: 112.0,
                            framed: true,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            AppI18n.t('auth.appName'),
                            style: ludiFont(
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              color: LudiColors.jadeDeep,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppI18n.t('auth.tagline'),
                            style: LudiText.subtitle(
                              color: LudiColors.inkSecondary,
                            ),
                          ),
                          const SizedBox(height: 24),
                          LudiCard(
                            bottomLip: true,
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildEmailField(),
                                const SizedBox(height: 14),
                                _buildPasswordField(),
                                const SizedBox(height: 14),
                                if (_errorMessage != null) ...[
                                  _buildErrorBox(),
                                  const SizedBox(height: 14),
                                ],
                                _buildSubmitButton(),
                                if (firebaseAvailable) ...[
                                  const SizedBox(height: 18),
                                  _buildDivider(),
                                  const SizedBox(height: 16),
                                  _buildGoogleButton(),
                                  if (!kIsWeb &&
                                      (defaultTargetPlatform ==
                                              TargetPlatform.iOS ||
                                          defaultTargetPlatform ==
                                              TargetPlatform.macOS)) ...[
                                    const SizedBox(height: 12),
                                    _buildAppleButton(),
                                  ],
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          _buildToggleRow(),
                          const SizedBox(height: 6),
                          _buildLegalLinks(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOtpBody(BuildContext context) {
    return OtpVerificationScreen(
      email: _pendingEmail ?? '',
      demoOtpHint: _demoOtpHint,
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      onVerify: _verifyOtp,
      onResend: _resendOtp,
      onBack: _backToForm,
    );
  }

  // ── Form field builders ──
  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      style: ludiFont(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: LudiColors.ink,
      ),
      decoration: _inputDecoration(
        AppI18n.t('auth.email'),
        AppI18n.t('auth.emailHint'),
        const Icon(Icons.email_outlined, size: 20, color: LudiColors.inkMuted),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return AppI18n.t('auth.enterEmail');
        }
        if (!value.contains('@')) {
          return AppI18n.t('auth.validEmail');
        }
        return null;
      },
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _submit(),
      style: ludiFont(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: LudiColors.ink,
      ),
      decoration: _inputDecoration(
        AppI18n.t('auth.password'),
        null,
        const Icon(Icons.lock_outlined, size: 20, color: LudiColors.inkMuted),
        suffixIcon: IconButton(
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          icon: Icon(
            _obscurePassword
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 20,
            color: LudiColors.inkMuted,
          ),
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return AppI18n.t('auth.enterPassword');
        }
        if (value.length < 6) {
          return AppI18n.t('auth.weakPassword');
        }
        return null;
      },
    );
  }

  InputDecoration _inputDecoration(
    String label,
    String? hint,
    Icon prefixIcon, {
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: LudiColors.ivoryCanvas,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: LudiColors.warmBorder, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: LudiColors.warmBorder, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: LudiColors.jade, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: LudiColors.coral, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: LudiColors.coral, width: 2),
      ),
      labelStyle: ludiFont(
        color: LudiColors.inkMuted,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: ludiFont(
        color: LudiColors.inkMuted,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildErrorBox() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: LudiColors.coralTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LudiColors.coralBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: LudiColors.coral,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: ludiFont(
                fontSize: 13,
                color: LudiColors.coralText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return Ludi3DButton(
      label: AppI18n.t(_isLogin ? 'auth.signIn' : 'auth.createAccount'),
      isLoading: _isLoading,
      onPressed: _isLoading ? null : _submit,
      height: 52,
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        const Expanded(child: Divider(color: LudiColors.warmBorder)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            AppI18n.t('auth.or'),
            style: ludiFont(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: LudiColors.inkMuted,
            ),
          ),
        ),
        const Expanded(child: Divider(color: LudiColors.warmBorder)),
      ],
    );
  }

  Widget _buildGoogleButton() {
    return Ludi3DButton.outlined(
      onPressed: _isLoading ? null : _signInWithGoogle,
      height: 50,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.g_mobiledata,
            size: 28,
            color: Color(0xFF4285F4),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              AppI18n.t('auth.continueWithGoogle'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ludiFont(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: LudiColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppleButton() {
    return Ludi3DButton(
      onPressed: _isLoading ? null : _signInWithApple,
      height: 50,
      backgroundColor: const Color(0xFF1F2220),
      lipColor: Colors.black,
      foregroundColor: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.apple, size: 22, color: Colors.white),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              AppI18n.t('auth.continueWithApple'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ludiFont(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          AppI18n.t(_isLogin ? 'auth.noAccount' : 'auth.haveAccount'),
          style: ludiFont(
            fontSize: 13.5,
            color: LudiColors.inkSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        TextButton(
          onPressed: () {
            setState(() {
              _isLogin = !_isLogin;
              _errorMessage = null;
            });
          },
          child: Text(
            AppI18n.t(_isLogin ? 'auth.signUp' : 'auth.signIn'),
            style: ludiFont(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: LudiColors.jade,
            ),
          ),
        ),
      ],
    );
  }

  static const _termsUrl =
      'https://garyhcy.github.io/mahjong-learning/legal/terms.html';
  static const _privacyUrl =
      'https://garyhcy.github.io/mahjong-learning/legal/privacy.html';

  Future<void> _openLegalUrl(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Widget _buildLegalLink(String label, String url, TextStyle style) {
    return InkWell(
      onTap: () => _openLegalUrl(url),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Container(
          padding: const EdgeInsets.only(bottom: 2),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: LudiColors.jade, width: 1.15),
            ),
          ),
          child: Text(label, style: style),
        ),
      ),
    );
  }

  Widget _buildLegalLinks() {
    final linkStyle = ludiFont(
      fontSize: 12.5,
      height: 1.5,
      fontWeight: FontWeight.w700,
      color: LudiColors.jade,
    );
    final mutedStyle = ludiFont(
      fontSize: 12,
      height: 1.5,
      color: LudiColors.inkMuted,
    );
    return Column(
      children: [
        Text(
          AppI18n.t('auth.legalPrefix'),
          textAlign: TextAlign.center,
          style: mutedStyle,
        ),
        const SizedBox(height: 4),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 2,
          children: [
            _buildLegalLink(
              AppI18n.t('settings.termsOfService'),
              _termsUrl,
              linkStyle,
            ),
            Text('·', style: mutedStyle),
            _buildLegalLink(
              AppI18n.t('settings.privacyPolicy'),
              _privacyUrl,
              linkStyle,
            ),
          ],
        ),
      ],
    );
  }
}

// ── OTP Verification Screen ──
class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({
    super.key,
    required this.email,
    this.demoOtpHint,
    required this.isLoading,
    this.errorMessage,
    required this.onVerify,
    required this.onResend,
    required this.onBack,
  });

  final String email;
  final String? demoOtpHint;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function(String code) onVerify;
  final Future<void> Function() onResend;
  final VoidCallback onBack;

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final List<TextEditingController> _controllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String _getOtpCode() {
    return _controllers.map((c) => c.text).join();
  }

  void _onChanged(int index, String value) {
    if (value.length == 1 && index < 5) {
      _focusNodes[index + 1].requestFocus();
    }
    // Auto-submit when all 6 digits are filled.
    if (_getOtpCode().length == 6) {
      _focusNodes[5].unfocus();
      widget.onVerify(_getOtpCode());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LudiColors.ivoryCanvas,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: LudiColors.ink),
          onPressed: widget.onBack,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: MascotWidget(
                      expression: MascotExpression.thinking,
                      size: 100.0,
                      framed: true,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    AppI18n.t('otp.title'),
                    textAlign: TextAlign.center,
                    style: LudiText.heading(color: LudiColors.ink),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppI18n.t('otp.sentTo').replaceAll('{email}', widget.email),
                    textAlign: TextAlign.center,
                    style: LudiText.subtitle(color: LudiColors.inkSecondary),
                  ),
                  if (widget.demoOtpHint != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: LudiColors.jadeTint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: LudiColors.jadeBorder),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: LudiColors.jade,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            AppI18n.t(
                              'otp.demoHint',
                            ).replaceAll('{code}', widget.demoOtpHint ?? ''),
                            style: ludiFont(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: LudiColors.jadeDeep,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  LudiCard(
                    bottomLip: true,
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildOtpFields(),
                        const SizedBox(height: 18),
                        if (widget.errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: LudiColors.coralTint,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: LudiColors.coralBorder),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  color: LudiColors.coral,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    widget.errorMessage!,
                                    style: ludiFont(
                                      fontSize: 13,
                                      color: LudiColors.coralText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        Ludi3DButton(
                          label: AppI18n.t('otp.verify'),
                          isLoading: widget.isLoading,
                          onPressed: widget.isLoading
                              ? null
                              : () {
                                  if (_getOtpCode().length == 6) {
                                    widget.onVerify(_getOtpCode());
                                  }
                                },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        AppI18n.t('otp.didntReceive'),
                        style: ludiFont(
                          fontSize: 13,
                          color: LudiColors.inkSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextButton(
                        onPressed: widget.isLoading ? null : widget.onResend,
                        child: Text(
                          AppI18n.t('otp.resend'),
                          style: ludiFont(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: LudiColors.jade,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOtpFields() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(6, (index) {
        return SizedBox(
          width: 44,
          child: TextField(
            controller: _controllers[index],
            focusNode: _focusNodes[index],
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 1,
            style: ludiFont(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: LudiColors.ink,
            ),
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: LudiColors.ivoryCanvas,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: LudiColors.warmBorder,
                  width: 1.5,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: LudiColors.warmBorder,
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: LudiColors.jade,
                  width: 2,
                ),
              ),
            ),
            onChanged: (value) => _onChanged(index, value),
          ),
        );
      }),
    );
  }
}
