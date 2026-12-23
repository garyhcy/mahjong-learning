import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/game_state.dart';
import '../services/app_i18n.dart';
import '../services/audio_service.dart';
import '../services/firebase_service.dart';
import '../services/progress_storage.dart';
import '../services/purchases_service.dart';
import '../theme/ludi_theme.dart';
import '../widgets/mascot_widget.dart';
import 'paywall_screen.dart';

String _getLeagueName(int xp) {
  if (xp >= 4000) return AppI18n.t('league.diamond');
  if (xp >= 2500) return AppI18n.t('league.emerald');
  if (xp >= 1200) return AppI18n.t('league.gold');
  if (xp >= 500) return AppI18n.t('league.silver');
  return AppI18n.t('league.bronze');
}

String _getLeagueEmoji(int xp) {
  if (xp >= 4000) return '👑';
  if (xp >= 2500) return '💎';
  if (xp >= 1200) return '🥇';
  if (xp >= 500) return '🥈';
  return '🥉';
}

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  bool _masterMode = false;
  int _tapCount = 0;
  bool _masterUnlocked = false;
  bool _notificationsEnabled = true;
  bool _soundEnabled = true;
  bool _hapticEnabled = true;
  bool _bgmEnabled = true;
  MascotExpression _selectedExpression = MascotExpression.happy;

  @override
  void initState() {
    super.initState();
    _loadAudioPrefs();
  }

  Future<void> _loadAudioPrefs() async {
    final audio = AudioService();
    await audio.init();
    final prefs = await SharedPreferences.getInstance();
    final savedNotifications = prefs.getBool('pref_notifications_enabled');
    final savedMascot = prefs.getString('pref_mascot_expression');
    MascotExpression? restoredExpr;
    if (savedMascot != null) {
      for (final expr in MascotExpression.values) {
        if (expr.name == savedMascot) {
          restoredExpr = expr;
          break;
        }
      }
    }
    if (mounted) {
      setState(() {
        _soundEnabled = audio.sfxEnabled;
        _hapticEnabled = audio.hapticEnabled;
        _bgmEnabled = audio.bgmEnabled;
        if (savedNotifications != null) {
          _notificationsEnabled = savedNotifications;
        }
        if (restoredExpr != null) {
          _selectedExpression = restoredExpr;
        }
      });
    }
  }

  bool _hasPasswordProvider() {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;
      return user.providerData.any((p) => p.providerId == 'password');
    } catch (_) {
      return false;
    }
  }

  String? _currentUserEmail() {
    try {
      return FirebaseAuth.instance.currentUser?.email;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = Provider.of<GameState>(context);

    return Scaffold(
      backgroundColor: LudiColors.ivoryTop,
      body: Stack(
        children: [
          const LudiIvoryBackdrop(),
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 44),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        AppI18n.t('settings.title'),
                        style: LudiText.display(color: LudiColors.ink),
                      ),
                      const SizedBox(height: 16),

                      // Profile Hero Card - tap 5 times on mascot in debug mode
                      // to reveal Master Mode
                      Container(
                        decoration: BoxDecoration(
                          color: LudiColors.jadeLip,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: LudiShadows.elevated,
                        ),
                        padding: const EdgeInsets.only(bottom: 4.5),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                LudiColors.jadeBright,
                                LudiColors.jade,
                                LudiColors.jadeDeep,
                              ],
                              stops: [0.0, 0.55, 1.0],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: Colors.white.withAlpha(42),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: () {
                                  if (!kDebugMode) return;
                                  _tapCount++;
                                  if (_tapCount >= 5 && !_masterUnlocked) {
                                    setState(() {
                                      _masterUnlocked = true;
                                    });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          AppI18n.t(
                                            'settings.masterModeUnlocked',
                                          ),
                                        ),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                },
                                child: MascotWidget(
                                  expression: _selectedExpression,
                                  size: 60,
                                  framed: true,
                                  backdropColor: LudiColors.ivoryElevated,
                                  ringColor: Colors.white.withAlpha(185),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      game.nickname,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ludiFont(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withAlpha(32),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Colors.white.withAlpha(48),
                                        ),
                                      ),
                                      child: Text(
                                        '${_getLeagueEmoji(game.xp)} ${_getLeagueName(game.xp)}',
                                        style: ludiFont(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: _showAvatarSelector,
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withAlpha(42),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.white.withAlpha(75),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.palette_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Master Mode Section (hidden until unlocked in debug)
                      if (_masterUnlocked) ...[
                        _sectionTitle('Developer'),
                        const SizedBox(height: 8),
                        _settingsCard([
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: LudiColors.emberTint,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.admin_panel_settings_rounded,
                                    color: LudiColors.ember,
                                    size: 19,
                                  ),
                                ),
                                const SizedBox(width: 13),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        AppI18n.t('settings.masterMode'),
                                        style: ludiFont(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: LudiColors.ink,
                                        ),
                                      ),
                                      Text(
                                        AppI18n.t('settings.masterModeDesc'),
                                        style: ludiFont(
                                          fontSize: 11.5,
                                          color: LudiColors.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: _masterMode,
                                  activeThumbColor: LudiColors.ember,
                                  activeTrackColor: LudiColors.ember.withAlpha(
                                    90,
                                  ),
                                  onChanged: (val) {
                                    setState(() => _masterMode = val);
                                    if (val) {
                                      game.activateMasterMode();
                                    } else {
                                      game.deactivateMasterMode();
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ]),
                        const SizedBox(height: 20),
                      ],

                      // Account section
                      _sectionTitle(AppI18n.t('settings.account')),
                      const SizedBox(height: 8),
                      _settingsCard([
                        _settingsRow(
                          Icons.badge_rounded,
                          AppI18n.t('settings.playerName'),
                          subtitle: game.nickname,
                          onTap: () => _showEditNameDialog(game),
                        ),
                        if (_hasPasswordProvider()) ...[
                          _settingsDivider(),
                          _settingsRow(
                            Icons.lock_rounded,
                            AppI18n.t('settings.changePassword'),
                            onTap: _showChangePasswordDialog,
                          ),
                        ],
                        _settingsDivider(),
                        _settingsRow(
                          Icons.email_rounded,
                          AppI18n.t('settings.email'),
                          subtitle:
                              _currentUserEmail() ??
                              AppI18n.t('settings.notSignedIn'),
                        ),
                      ]),
                      const SizedBox(height: 20),

                      // Preferences section
                      _sectionTitle(AppI18n.t('settings.preferences')),
                      const SizedBox(height: 8),
                      _settingsCard([
                        _settingsToggle(
                          Icons.notifications_rounded,
                          AppI18n.t('settings.notifications'),
                          _notificationsEnabled,
                          (v) async {
                            setState(() => _notificationsEnabled = v);
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool(
                              'pref_notifications_enabled',
                              v,
                            );
                          },
                        ),
                        _settingsDivider(),
                        _settingsToggle(
                          Icons.volume_up_rounded,
                          AppI18n.t('settings.soundEffects'),
                          _soundEnabled,
                          (v) {
                            setState(() {
                              _soundEnabled = v;
                              AudioService().setSfxEnabled(v);
                            });
                          },
                        ),
                        _settingsDivider(),
                        _settingsToggle(
                          Icons.music_note_rounded,
                          AppI18n.t('settings.bgm'),
                          _bgmEnabled,
                          (v) {
                            setState(() {
                              _bgmEnabled = v;
                              AudioService().setBgmEnabled(v);
                            });
                          },
                        ),
                        _settingsDivider(),
                        _settingsToggle(
                          Icons.vibration_rounded,
                          AppI18n.t('settings.hapticFeedback'),
                          _hapticEnabled,
                          (v) {
                            setState(() {
                              _hapticEnabled = v;
                              AudioService().setHapticEnabled(v);
                            });
                          },
                        ),
                        _settingsDivider(),
                        _settingsRow(
                          Icons.language_rounded,
                          AppI18n.t('settings.language'),
                          subtitle: AppI18n.current == DisplayLang.zh
                              ? '中文'
                              : 'English',
                          onTap: _showLanguageSheet,
                        ),
                        _settingsDivider(),
                        _settingsRow(
                          Icons.public_rounded,
                          AppI18n.t('settings.region'),
                          subtitle: FirebaseService.getRegionDisplayName(
                            game.region,
                          ),
                          onTap: () => _showRegionSheet(game),
                        ),
                      ]),
                      const SizedBox(height: 20),

                      // Learning section
                      _sectionTitle(AppI18n.t('settings.learning')),
                      const SizedBox(height: 8),
                      _settingsCard([
                        _settingsRow(
                          Icons.restart_alt_rounded,
                          AppI18n.t('settings.resetProgress'),
                          isDestructive: true,
                          onTap: _showResetDialog,
                        ),
                      ]),
                      const SizedBox(height: 20),

                      // Subscription
                      _sectionTitle(AppI18n.t('settings.subscription')),
                      const SizedBox(height: 8),
                      if (game.isPremium)
                        Container(
                          decoration: BoxDecoration(
                            color: LudiColors.jadeLip,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: LudiShadows.card,
                          ),
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [LudiColors.jade, LudiColors.jadeDeep],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: LudiColors.goldBright.withAlpha(110),
                                width: 1.25,
                              ),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withAlpha(30),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.verified_rounded,
                                    color: LudiColors.goldGlow,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  AppI18n.t('settings.proActive'),
                                  style: ludiFont(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  AppI18n.t('settings.proActiveDesc'),
                                  style: ludiFont(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withAlpha(225),
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            color: LudiColors.goldLip,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: LudiColors.gold.withAlpha(65),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  LudiColors.goldGlow,
                                  LudiColors.gold,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withAlpha(80),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withAlpha(42),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.workspace_premium_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  AppI18n.t('settings.upgradeToPro'),
                                  style: ludiFont(
                                    fontSize: 18.5,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  AppI18n.t('settings.upgradeDesc'),
                                  style: ludiFont(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withAlpha(235),
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 14),
                                Ludi3DButton.outlined(
                                  label: AppI18n.t('settings.viewPlans'),
                                  expand: false,
                                  height: 44,
                                  lipHeight: 3,
                                  borderRadius: 13,
                                  fontSize: 14.5,
                                  foregroundColor: LudiColors.goldText,
                                  borderColor: Colors.white,
                                  lipColor: LudiColors.goldLip,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 28,
                                  ),
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const PaywallScreen(),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 20),

                      // About section
                      _sectionTitle(AppI18n.t('settings.about')),
                      const SizedBox(height: 8),
                      _settingsCard([
                        _settingsRow(
                          Icons.info_rounded,
                          AppI18n.t('settings.version'),
                          subtitle: '1.0.1',
                        ),
                        _settingsDivider(),
                        _settingsRow(
                          Icons.description_rounded,
                          AppI18n.t('settings.termsOfService'),
                          onTap: () => _openExternalUrl(
                            'https://garyhcy.github.io/mahjong-learning/legal/terms.html',
                          ),
                        ),
                        _settingsDivider(),
                        _settingsRow(
                          Icons.privacy_tip_rounded,
                          AppI18n.t('settings.privacyPolicy'),
                          onTap: () => _openExternalUrl(
                            'https://garyhcy.github.io/mahjong-learning/legal/privacy.html',
                          ),
                        ),
                        _settingsDivider(),
                        _settingsRow(
                          Icons.help_rounded,
                          AppI18n.t('settings.helpSupport'),
                          onTap: () => _showSupportDialog(isFeedback: false),
                        ),
                        _settingsDivider(),
                        _settingsRow(
                          Icons.feedback_rounded,
                          AppI18n.t('settings.sendFeedback'),
                          onTap: () => _showSupportDialog(isFeedback: true),
                        ),
                      ]),
                      const SizedBox(height: 20),

                      // Logout
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                backgroundColor: LudiColors.ivoryElevated,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                title: Text(
                                  AppI18n.t('settings.signOut'),
                                  style: ludiFont(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                    color: LudiColors.ink,
                                  ),
                                ),
                                content: Text(
                                  AppI18n.t('settings.signOutConfirm'),
                                  style: ludiFont(
                                    color: LudiColors.inkSecondary,
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: Text(
                                      AppI18n.t('common.cancel'),
                                      style: ludiFont(
                                        color: LudiColors.jade,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  ElevatedButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: LudiColors.coral,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      AppI18n.t('settings.signOut'),
                                      style: ludiFont(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed != true) return;
                            try {
                              await FirebaseService.signOut();
                            } catch (_) {}
                            if (context.mounted) {
                              final game = context.read<GameState>();
                              game.disableCloudSync();
                              game.loadFromStorage();
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: LudiColors.ivoryElevated,
                            foregroundColor: LudiColors.coralText,
                            side: const BorderSide(
                              color: LudiColors.coralBorder,
                              width: 1.4,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: Text(
                            AppI18n.t('settings.signOut'),
                            style: ludiFont(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: LudiColors.coralText,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Delete Account - placed at the very bottom, isolated (Apple requires it)
                      _sectionTitle(AppI18n.t('settings.accountManagement')),
                      const SizedBox(height: 8),
                      _settingsCard([
                        _settingsRow(
                          Icons.delete_forever_rounded,
                          AppI18n.t('settings.deleteAccount'),
                          isDestructive: true,
                          onTap: _showDeleteAccountDialog,
                        ),
                      ]),
                      const SizedBox(height: 60),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title.toUpperCase(),
        style: ludiFont(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: LudiColors.inkMuted,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  Widget _settingsCard(List<Widget> children) {
    return LudiCard(
      padding: const EdgeInsets.symmetric(vertical: 4),
      borderRadius: 18,
      child: Column(children: children),
    );
  }

  Widget _settingsRow(
    IconData icon,
    String title, {
    String? subtitle,
    bool isDestructive = false,
    VoidCallback? onTap,
  }) {
    final accent = isDestructive ? LudiColors.coral : LudiColors.jade;
    final accentBg = isDestructive ? LudiColors.coralTint : LudiColors.jadeTint;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accentBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: accent),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                title,
                style: ludiFont(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: isDestructive ? LudiColors.coralText : LudiColors.ink,
                ),
              ),
            ),
            if (subtitle != null)
              Flexible(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ludiFont(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: LudiColors.inkMuted,
                  ),
                ),
              ),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: LudiColors.inkMuted,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _settingsToggle(
    IconData icon,
    String title,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: LudiColors.jadeTint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: LudiColors.jade),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              title,
              style: ludiFont(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: LudiColors.ink,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: LudiColors.jade,
            activeTrackColor: LudiColors.jadeBorder,
          ),
        ],
      ),
    );
  }

  Widget _settingsDivider() {
    return const Padding(
      padding: EdgeInsets.only(left: 62, right: 16),
      child: Divider(height: 1, color: LudiColors.divider),
    );
  }

  void _showEditNameDialog(GameState game) {
    final controller = TextEditingController(
      text: game.nickname.isNotEmpty ? game.nickname : '',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: LudiColors.ivoryElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppI18n.t('settings.editNickname'),
          style: ludiFont(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: LudiColors.ink,
          ),
        ),
        content: TextField(
          controller: controller,
          maxLength: 16,
          decoration: InputDecoration(
            hintText: AppI18n.t('settings.enterNickname'),
            hintStyle: ludiFont(color: LudiColors.inkMuted),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: LudiColors.jade, width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              AppI18n.t('common.cancel'),
              style: ludiFont(
                color: LudiColors.inkMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                game.setNickname(controller.text.trim());
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: LudiColors.jade,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              AppI18n.t('common.save'),
              style: ludiFont(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  void _showAvatarSelector() {
    final expressions = [
      {'expr': MascotExpression.happy, 'label': AppI18n.t('mascot.happy')},
      {
        'expr': MascotExpression.thinking,
        'label': AppI18n.t('mascot.thinking'),
      },
      {'expr': MascotExpression.excited, 'label': AppI18n.t('mascot.excited')},
      {'expr': MascotExpression.content, 'label': AppI18n.t('mascot.content')},
      {'expr': MascotExpression.sad, 'label': AppI18n.t('mascot.sad')},
      {'expr': MascotExpression.wink, 'label': AppI18n.t('mascot.wink')},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: LudiColors.ivoryCanvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: LudiColors.warmBorderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              AppI18n.t('settings.chooseMascot'),
              style: ludiFont(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: LudiColors.ink,
              ),
            ),
            const SizedBox(height: 18),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.88,
              ),
              itemCount: expressions.length,
              itemBuilder: (context, index) {
                final item = expressions[index];
                final expr = item['expr'] as MascotExpression;
                final label = item['label'] as String;
                final isSelected = _selectedExpression == expr;
                return GestureDetector(
                  onTap: () async {
                    setState(() => _selectedExpression = expr);
                    Navigator.pop(ctx);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString('pref_mascot_expression', expr.name);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? LudiColors.jadeTint
                          : LudiColors.ivoryElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? LudiColors.jade
                            : LudiColors.warmBorder,
                        width: isSelected ? 2 : 1.25,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        MascotWidget(expression: expr, size: 48),
                        const SizedBox(height: 6),
                        Text(
                          label,
                          style: ludiFont(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? LudiColors.jadeDeep
                                : LudiColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _showLanguageSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        DisplayLang pendingLang = AppI18n.current;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: LudiColors.ivoryCanvas,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: LudiColors.warmBorderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppI18n.t('more.language'),
                    style: ludiFont(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: LudiColors.ink,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _langOption('中文', pendingLang == DisplayLang.zh, () {
                        pendingLang = DisplayLang.zh;
                        setSheetState(() {});
                      }),
                      const SizedBox(width: 12),
                      _langOption('English', pendingLang == DisplayLang.en, () {
                        pendingLang = DisplayLang.en;
                        setSheetState(() {});
                      }),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Ludi3DButton(
                    label: pendingLang == DisplayLang.zh ? '完成' : 'Done',
                    height: 50,
                    onPressed: () async {
                      Navigator.pop(ctx);
                      AppI18n.set(pendingLang);
                      final p = await SharedPreferences.getInstance();
                      await p.setString(
                        'app_display_lang',
                        pendingLang == DisplayLang.zh ? 'zh' : 'en',
                      );
                      if (!mounted) return;
                      context.read<AppI18n>().renotify();
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showRegionSheet(GameState game) {
    String pending = game.region;
    String query = '';
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final filtered = FirebaseService.kSupportedRegions.where((code) {
              final name = FirebaseService.getRegionDisplayName(
                code,
              ).toLowerCase();
              return name.contains(query.toLowerCase()) ||
                  code.toLowerCase().contains(query.toLowerCase());
            }).toList();
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Container(
                height: MediaQuery.of(ctx).size.height * 0.75,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                decoration: const BoxDecoration(
                  color: LudiColors.ivoryCanvas,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: LudiColors.warmBorderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppI18n.t('settings.region'),
                      style: ludiFont(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: LudiColors.ink,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        color: LudiColors.ivoryElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: LudiColors.warmBorder),
                      ),
                      child: TextField(
                        onChanged: (v) => setSheetState(() => query = v),
                        decoration: InputDecoration(
                          hintText: AppI18n.current == DisplayLang.zh
                              ? '搜尋國家'
                              : 'Search country',
                          hintStyle: ludiFont(color: LudiColors.inkMuted),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: LudiColors.inkMuted,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                        ),
                        style: ludiFont(fontSize: 15, color: LudiColors.ink),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Text(
                                AppI18n.current == DisplayLang.zh
                                    ? '找不到國家'
                                    : 'No country found',
                                style: ludiFont(color: LudiColors.inkMuted),
                              ),
                            )
                          : ListView.builder(
                              itemCount: filtered.length,
                              itemBuilder: (ctx, index) {
                                final code = filtered[index];
                                final selected = code == pending;
                                return ListTile(
                                  onTap: () =>
                                      setSheetState(() => pending = code),
                                  dense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              FirebaseService
                                                  .getRegionDisplayName(code),
                                              style: ludiFont(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: selected
                                                    ? LudiColors.jadeDeep
                                                    : LudiColors.ink,
                                              ),
                                            ),
                                            Text(
                                              code,
                                              style: ludiFont(
                                                fontSize: 12,
                                                color: LudiColors.inkMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (selected)
                                        const Icon(
                                          Icons.check_circle,
                                          color: LudiColors.jade,
                                          size: 22,
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 12),
                    Ludi3DButton(
                      label: AppI18n.current == DisplayLang.zh ? '完成' : 'Done',
                      height: 50,
                      onPressed: () async {
                        Navigator.pop(ctx);
                        if (pending == game.region) return;
                        game.setRegion(pending);
                        final uid = game.currentUid;
                        if (uid != null) {
                          await FirebaseService.saveRegion(uid, pending);
                        }
                        final p = await SharedPreferences.getInstance();
                        await p.setString('manual_region', pending);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(AppI18n.t('settings.regionUpdated')),
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _langOption(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: selected ? LudiColors.jadeTint : LudiColors.ivoryElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? LudiColors.jade : LudiColors.warmBorder,
              width: selected ? 2 : 1.25,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: ludiFont(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: selected ? LudiColors.jadeDeep : LudiColors.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }

  void _showChangePasswordDialog() {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: LudiColors.ivoryElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppI18n.t('settings.changePassword'),
          style: ludiFont(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: LudiColors.ink,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: AppI18n.t('settings.currentPassword'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: AppI18n.t('settings.newPassword'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: confirmController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: AppI18n.t('settings.confirmPassword'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              AppI18n.t('common.cancel'),
              style: ludiFont(
                color: LudiColors.inkMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (newController.text != confirmController.text) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(AppI18n.t('settings.passwordsNoMatch')),
                  ),
                );
                return;
              }
              if (newController.text.length < 6) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(AppI18n.t('auth.weakPassword'))),
                );
                return;
              }
              try {
                final user = FirebaseAuth.instance.currentUser;
                if (user != null && user.email != null) {
                  final cred = EmailAuthProvider.credential(
                    email: user.email!,
                    password: currentController.text,
                  );
                  await user.reauthenticateWithCredential(cred);
                  await user.updatePassword(newController.text);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(AppI18n.t('settings.passwordUpdated')),
                      ),
                    );
                  }
                }
              } on FirebaseAuthException catch (e) {
                String msg = AppI18n.t('settings.passwordChangeFailed');
                if (e.code == 'wrong-password') {
                  msg = AppI18n.t('settings.currentPasswordWrong');
                }
                if (e.code == 'requires-recent-login') {
                  msg = AppI18n.t('settings.reloginRequired');
                }
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(msg)));
              } catch (_) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(AppI18n.t('settings.passwordChangeFailed')),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: LudiColors.jade,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              AppI18n.t('common.update'),
              style: ludiFont(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    int step = 0;
    final confirmController = TextEditingController();
    bool isDeleting = false;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final messages = [
            AppI18n.t('delete.warning1'),
            AppI18n.t('delete.warning2'),
            AppI18n.t('delete.typeDeletePrompt'),
          ];
          if (step < 2) {
            return AlertDialog(
              backgroundColor: LudiColors.ivoryElevated,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                step == 0
                    ? AppI18n.t('delete.title')
                    : AppI18n.t('delete.finalWarning'),
                style: ludiFont(
                  fontWeight: FontWeight.w800,
                  color: LudiColors.coralText,
                ),
              ),
              content: Text(
                messages[step],
                style: ludiFont(color: LudiColors.inkSecondary),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    AppI18n.t('common.cancel'),
                    style: ludiFont(
                      color: LudiColors.jade,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => setDialogState(() => step++),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LudiColors.coral,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    AppI18n.t('common.continue'),
                    style: ludiFont(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            );
          }
          // Step 2: type DELETE
          return AlertDialog(
            backgroundColor: LudiColors.ivoryElevated,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              AppI18n.t('delete.typeDeleteTitle'),
              style: ludiFont(
                fontWeight: FontWeight.w800,
                color: LudiColors.coralText,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  messages[2],
                  style: ludiFont(color: LudiColors.inkSecondary),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: confirmController,
                  enabled: !isDeleting,
                  decoration: InputDecoration(
                    hintText: 'DELETE',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: LudiColors.coral,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isDeleting ? null : () => Navigator.pop(ctx),
                child: Text(
                  AppI18n.t('common.cancel'),
                  style: ludiFont(
                    color: LudiColors.jade,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: isDeleting
                    ? null
                    : () async {
                        if (confirmController.text.trim().toUpperCase() !=
                            'DELETE') {
                          return;
                        }
                        setDialogState(() => isDeleting = true);
                        final user = FirebaseAuth.instance.currentUser;
                        Map<String, dynamic>? backupSnapshot;
                        bool docDeleted = false;
                        try {
                          if (user != null) {
                            backupSnapshot =
                                await FirebaseService.snapshotAndDeleteUserData(
                                  user.uid,
                                );
                            docDeleted = true;
                            await user.delete();
                          }
                          await PurchasesService.logout();
                          await ProgressStorage.clearAllUserData();
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            final game = context.read<GameState>();
                            game.disableCloudSync();
                            await game.resetProgress();
                          }
                        } on FirebaseAuthException catch (e) {
                          if (docDeleted &&
                              backupSnapshot != null &&
                              user != null) {
                            try {
                              await FirebaseService.restoreUserData(
                                user.uid,
                                backupSnapshot,
                              );
                            } catch (_) {}
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            String msg = AppI18n.t('delete.failed');
                            if (e.code == 'requires-recent-login') {
                              msg = AppI18n.t('settings.reloginRequired');
                            }
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text(msg)));
                          }
                        } catch (_) {
                          if (docDeleted &&
                              backupSnapshot != null &&
                              user != null) {
                            try {
                              await FirebaseService.restoreUserData(
                                user.uid,
                                backupSnapshot,
                              );
                            } catch (_) {}
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(AppI18n.t('delete.failed')),
                              ),
                            );
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: LudiColors.coral,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  AppI18n.t('delete.confirm'),
                  style: ludiFont(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ).whenComplete(confirmController.dispose);
  }

  Future<void> _openExternalUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(url)));
    }
  }

  void _showSupportDialog({required bool isFeedback}) {
    const email = 'ludi.gameandteach@gmail.com';
    final isZh = AppI18n.current == DisplayLang.zh;
    final title = isFeedback
        ? AppI18n.t('settings.sendFeedback')
        : AppI18n.t('settings.helpSupport');
    final body = isFeedback
        ? (isZh
              ? '歡迎把建議、規則疑問或問題發送至：\n$email'
              : 'Share suggestions, rules questions, or bug reports with us at:\n$email')
        : (isZh
              ? '如需帳戶或訂閱協助，請聯絡我們的支援團隊：\n$email'
              : 'Need help with your account, lessons, or subscription? Contact us at:\n$email');
    final subject = isFeedback ? 'Ludi Feedback' : 'Ludi Support';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: LudiColors.ivoryElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: ludiFont(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: LudiColors.ink,
          ),
        ),
        content: Text(body, style: ludiFont(color: LudiColors.inkSecondary)),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(const ClipboardData(text: email));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(isZh ? '已複製支援電郵' : 'Support email copied'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: Text(
              AppI18n.t('community.copy'),
              style: ludiFont(
                color: LudiColors.jade,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openExternalUrl(
                'mailto:$email?subject=${Uri.encodeComponent(subject)}',
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: LudiColors.jade,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              isZh ? '發送電郵' : 'Email Us',
              style: ludiFont(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  void _showResetDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: LudiColors.ivoryElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          AppI18n.t('settings.resetProgress'),
          style: ludiFont(
            fontWeight: FontWeight.w800,
            fontSize: 18,
            color: LudiColors.ink,
          ),
        ),
        content: Text(
          AppI18n.t('settings.resetConfirm'),
          style: ludiFont(color: LudiColors.inkSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              AppI18n.t('common.cancel'),
              style: ludiFont(
                color: LudiColors.inkMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              final game = context.read<GameState>();
              game.resetProgress();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: LudiColors.coral,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              AppI18n.t('common.reset'),
              style: ludiFont(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
