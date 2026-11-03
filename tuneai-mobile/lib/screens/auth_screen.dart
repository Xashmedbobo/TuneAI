import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/auth_storage.dart';
import '../widgets/ui_kit.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

enum _AuthPanel { signIn, forgot, reset }

class _AuthScreenState extends State<AuthScreen> {
  int _segmentIndex = 0;
  _AuthPanel _panel = _AuthPanel.signIn;

  final _loginEmailController = TextEditingController(
    text: kDebugMode ? 'dev@tuneai.local' : '',
  );
  final _loginPasswordController = TextEditingController(
    text: kDebugMode ? 'Admin123!' : '',
  );

  final _regNameController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPasswordController = TextEditingController();
  final _forgotEmailController = TextEditingController(
    text: kDebugMode ? 'dev@tuneai.local' : '',
  );
  final _resetEmailController = TextEditingController();
  final _resetTokenController = TextEditingController();
  final _resetPasswordController = TextEditingController();
  final _resetConfirmController = TextEditingController();
  late final TextEditingController _apiUrlController;

  bool _obscureLoginPassword = true;
  bool _obscureRegPassword = true;
  bool _obscureResetPassword = true;
  bool _checkingApi = false;
  bool _resetBusy = false;
  String? _apiStatus;
  String? _devResetTokenHint;

  @override
  void initState() {
    super.initState();
    _apiUrlController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final api = context.read<ApiService>();
      final saved = await AuthStorage.getCustomApiBaseUrl();
      if (!mounted) return;
      // Old emulator-only default breaks real USB devices; migrate to loopback + adb reverse.
      final staleEmulatorOnly = saved != null && saved.contains('10.0.2.2');
      if (staleEmulatorOnly || saved == null || saved.isEmpty) {
        final usbUrl = TuneAIConstants.defaultUsbAndroidApiBaseUrl;
        api.updateBaseUrl(usbUrl);
        if (staleEmulatorOnly) {
          await AuthStorage.setCustomApiBaseUrl(usbUrl);
        }
        _apiUrlController.text = usbUrl;
      } else {
        api.updateBaseUrl(saved);
        _apiUrlController.text = saved;
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _regNameController.dispose();
    _regEmailController.dispose();
    _regPasswordController.dispose();
    _forgotEmailController.dispose();
    _resetEmailController.dispose();
    _resetTokenController.dispose();
    _resetPasswordController.dispose();
    _resetConfirmController.dispose();
    _apiUrlController.dispose();
    super.dispose();
  }

  Future<void> _applyApiUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    final api = context.read<ApiService>();
    api.updateBaseUrl(trimmed);
    await AuthStorage.setCustomApiBaseUrl(trimmed);
    if (!mounted) return;
    setState(() {
      _apiUrlController.text = api.baseUrl;
      _apiStatus = null;
    });
    _showToast(context.l10n.t('apiUrlSaved'));
  }

  Future<void> _testApiConnection() async {
    setState(() {
      _checkingApi = true;
      _apiStatus = null;
    });
    final api = context.read<ApiService>();
    final ok = await api.pingHealth();
    if (!mounted) return;
    setState(() {
      _checkingApi = false;
      _apiStatus = ok
          ? context.l10n.t('statusConnectedHealthy', {'detail': 'OK'})
          : context.l10n.t('statusUnreachable', {'error': api.baseUrl});
    });
  }

  Future<void> _handleForgotPassword() async {
    final l10n = context.l10n;
    final email = _forgotEmailController.text.trim();
    if (email.isEmpty) {
      _showToast(l10n.t('pleaseEnterEmail'));
      return;
    }
    setState(() => _resetBusy = true);
    try {
      final result = await context.read<ApiService>().forgotPassword(email);
      if (!mounted) return;
      final token = result['developmentResetToken'] as String?;
      _resetEmailController.text = email;
      if (token != null && token.isNotEmpty) {
        _resetTokenController.text = token;
        setState(() {
          _devResetTokenHint = l10n.t('devResetTokenHint', {'token': token});
          _panel = _AuthPanel.reset;
        });
      } else {
        setState(() => _devResetTokenHint = null);
        _showToast(result['message'] as String? ?? l10n.t('forgotPasswordSent'));
        setState(() => _panel = _AuthPanel.reset);
      }
    } catch (e) {
      if (!mounted) return;
      _showToast(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _resetBusy = false);
    }
  }

  Future<void> _handleResetPassword() async {
    final l10n = context.l10n;
    final email = _resetEmailController.text.trim();
    final token = _resetTokenController.text.trim();
    final password = _resetPasswordController.text;
    final confirm = _resetConfirmController.text;
    if (email.isEmpty || token.isEmpty || password.isEmpty) {
      _showToast(l10n.t('pleaseCompleteRegistrationFields'));
      return;
    }
    if (password.length < 6) {
      _showToast(l10n.t('passwordMinSixCharacters'));
      return;
    }
    if (password != confirm) {
      _showToast(l10n.t('passwordsDoNotMatch'));
      return;
    }
    setState(() => _resetBusy = true);
    try {
      await context.read<ApiService>().resetPassword(
            email: email,
            token: token,
            newPassword: password,
          );
      if (!mounted) return;
      _loginEmailController.text = email;
      _loginPasswordController.clear();
      setState(() {
        _panel = _AuthPanel.signIn;
        _segmentIndex = 0;
        _devResetTokenHint = null;
      });
      _showToast(l10n.t('passwordResetSuccess'));
    } catch (e) {
      if (!mounted) return;
      _showToast(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _resetBusy = false);
    }
  }

  Future<void> _handleLogin() async {
    final l10n = context.l10n;
    final email = _loginEmailController.text.trim();
    final password = _loginPasswordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showToast(l10n.t('pleaseEnterEmailAndPassword'));
      return;
    }

    final auth = context.read<AuthProvider>();
    final success = await auth.login(email, password);

    if (success && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else if (mounted) {
      final msg = auth.errorMessage;
      _showToast(
        msg != null && msg.isNotEmpty
            ? l10n.maybeTranslate(msg)
            : l10n.t('loginFailed'),
      );
    }
  }

  Future<void> _handleRegister() async {
    final l10n = context.l10n;
    final name = _regNameController.text.trim();
    final email = _regEmailController.text.trim();
    final password = _regPasswordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      _showToast(l10n.t('pleaseCompleteRegistrationFields'));
      return;
    }

    if (password.length < 6) {
      _showToast(l10n.t('passwordMinSixCharacters'));
      return;
    }

    final auth = context.read<AuthProvider>();
    final success = await auth.register(email, password, name);

    if (success && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else if (mounted) {
      final msg = auth.errorMessage;
      _showToast(
        msg != null && msg.isNotEmpty
            ? l10n.maybeTranslate(msg)
            : l10n.t('registrationFailed'),
      );
    }
  }

  void _showToast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  void _showComingSoon(String providerLabel) {
    _showToast(context.l10n.t('socialLoginComingSoon', {'provider': providerLabel}));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = context.watch<AuthProvider>();
    final isLoading = auth.status == AuthStatus.loading;
    final isLogin = _segmentIndex == 0;

    return Scaffold(
      backgroundColor: TuneAITheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const TuneLogoMark(size: 40),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                l10n.t('welcomeToTuneAI'),
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: TuneAITheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.t('signInOrCreateAccount'),
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: TuneAITheme.textSecondary,
                ),
              ),
              const SizedBox(height: 28),
              if (_panel == _AuthPanel.signIn) ...[
                _AuthSegmentedControl(
                  index: _segmentIndex,
                  onChanged: (i) => setState(() => _segmentIndex = i),
                ),
                const SizedBox(height: 24),
                SoftCard(
                  padding: const EdgeInsets.all(20),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: isLogin
                        ? _LoginForm(
                            key: const ValueKey('login'),
                            emailController: _loginEmailController,
                            passwordController: _loginPasswordController,
                            obscurePassword: _obscureLoginPassword,
                            onToggleObscure: () =>
                                setState(() => _obscureLoginPassword = !_obscureLoginPassword),
                            onForgotPassword: () => setState(() {
                              _forgotEmailController.text = _loginEmailController.text;
                              _panel = _AuthPanel.forgot;
                            }),
                          )
                        : _RegisterForm(
                            key: const ValueKey('register'),
                            nameController: _regNameController,
                            emailController: _regEmailController,
                            passwordController: _regPasswordController,
                            obscurePassword: _obscureRegPassword,
                            onToggleObscure: () =>
                                setState(() => _obscureRegPassword = !_obscureRegPassword),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: isLogin ? l10n.t('login') : l10n.t('register'),
                  loading: isLoading,
                  onPressed: isLoading
                      ? null
                      : (isLogin ? _handleLogin : _handleRegister),
                ),
              ] else if (_panel == _AuthPanel.forgot) ...[
                SoftCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.t('forgotPasswordTitle'),
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w800, fontSize: 18),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.t('forgotPasswordSubtitle'),
                        style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _forgotEmailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: l10n.t('emailOrPhone'),
                          prefixIcon: Icon(Icons.alternate_email_rounded, color: TuneAITheme.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: l10n.t('sendResetLink'),
                  loading: _resetBusy,
                  onPressed: _resetBusy ? null : _handleForgotPassword,
                ),
                TextButton(
                  onPressed: () => setState(() => _panel = _AuthPanel.signIn),
                  child: Text(l10n.t('backToLogin')),
                ),
              ] else ...[
                SoftCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.t('resetPasswordTitle'),
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w800, fontSize: 18),
                      ),
                      if (_devResetTokenHint != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _devResetTokenHint!,
                          style: GoogleFonts.outfit(color: TuneAITheme.warning, fontSize: 11, height: 1.35),
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextField(
                        controller: _resetEmailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(labelText: l10n.t('emailOrPhone')),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _resetTokenController,
                        decoration: InputDecoration(labelText: l10n.t('resetToken')),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _resetPasswordController,
                        obscureText: _obscureResetPassword,
                        decoration: InputDecoration(
                          labelText: l10n.t('newPassword'),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureResetPassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: TuneAITheme.textSecondary,
                            ),
                            onPressed: () =>
                                setState(() => _obscureResetPassword = !_obscureResetPassword),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _resetConfirmController,
                        obscureText: true,
                        decoration: InputDecoration(labelText: l10n.t('confirmNewPassword')),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: l10n.t('resetPassword'),
                  loading: _resetBusy,
                  onPressed: _resetBusy ? null : _handleResetPassword,
                ),
                TextButton(
                  onPressed: () => setState(() => _panel = _AuthPanel.signIn),
                  child: Text(l10n.t('backToLogin')),
                ),
              ],
              if (kDebugMode && isLogin && _panel == _AuthPanel.signIn) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.t('debugSeedCredentials'),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    color: TuneAITheme.warning,
                    fontSize: 12,
                  ),
                ),
              ],
              if (kDebugMode) ...[
                const SizedBox(height: 20),
                SoftCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.t('serverConnection'),
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.t('usbAndroidAdbHint'),
                        style: GoogleFonts.outfit(
                          color: TuneAITheme.textTertiary,
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _apiUrlController,
                        decoration: InputDecoration(
                          labelText: l10n.t('apiBaseUrl'),
                          prefixIcon: Icon(
                            Icons.dns_outlined,
                            color: TuneAITheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ActionChip(
                            label: Text(l10n.t('presetUsbAndroid')),
                            onPressed: () => _applyApiUrl(
                              TuneAIConstants.defaultUsbAndroidApiBaseUrl,
                            ),
                          ),
                          ActionChip(
                            label: Text(l10n.t('presetAndroidEmulator')),
                            onPressed: () => _applyApiUrl(
                              TuneAIConstants.defaultAndroidEmulatorApiBaseUrl,
                            ),
                          ),
                          ActionChip(
                            label: Text(l10n.t('presetPhysicalDeviceLan')),
                            onPressed: () => _applyApiUrl(
                              TuneAIConstants.exampleLanApiBaseUrl,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _checkingApi ? null : _testApiConnection,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _checkingApi
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(Icons.network_check_rounded, size: 18),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      l10n.t('testConnection'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _applyApiUrl(_apiUrlController.text),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.save_outlined, size: 18),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      l10n.save,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_apiStatus != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _apiStatus!,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _apiStatus == l10n.t('statusConnectedHealthy')
                                ? TuneAITheme.success
                                : TuneAITheme.warning,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(child: Divider(color: TuneAITheme.border)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      l10n.t('orContinueWith'),
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: TuneAITheme.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: TuneAITheme.border)),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                l10n.t('socialLoginHint'),
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: TuneAITheme.textTertiary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _SocialIconButton(
                    icon: Icons.g_mobiledata_rounded,
                    label: l10n.t('google'),
                    onTap: () => _showComingSoon(l10n.t('google')),
                  ),
                  const SizedBox(width: 16),
                  _SocialIconButton(
                    icon: Icons.apple,
                    label: l10n.t('apple'),
                    onTap: () => _showComingSoon(l10n.t('apple')),
                  ),
                  const SizedBox(width: 16),
                  _SocialIconButton(
                    icon: Icons.send_rounded,
                    label: l10n.t('telegram'),
                    onTap: () => _showComingSoon(l10n.t('telegram')),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthSegmentedControl extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;

  const _AuthSegmentedControl({
    required this.index,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: TuneAITheme.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TuneAITheme.border),
      ),
      child: Row(
        children: [
          _segmentTab(l10n.t('login'), 0),
          _segmentTab(l10n.t('register'), 1),
        ],
      ),
    );
  }

  Widget _segmentTab(String label, int tabIndex) {
    final selected = index == tabIndex;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(tabIndex),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? TuneAITheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: selected ? TuneAITheme.cardShadow : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: selected ? TuneAITheme.primary : TuneAITheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginForm extends StatelessWidget {
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final VoidCallback onToggleObscure;
  final VoidCallback onForgotPassword;

  const _LoginForm({
    super.key,
    required this.emailController,
    required this.passwordController,
    required this.obscurePassword,
    required this.onToggleObscure,
    required this.onForgotPassword,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: l10n.t('emailOrPhone'),
            prefixIcon: Icon(Icons.alternate_email_rounded, color: TuneAITheme.textSecondary),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: passwordController,
          obscureText: obscurePassword,
          decoration: InputDecoration(
            labelText: l10n.t('password'),
            prefixIcon: Icon(Icons.lock_outline_rounded, color: TuneAITheme.textSecondary),
            suffixIcon: IconButton(
              icon: Icon(
                obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: TuneAITheme.textSecondary,
              ),
              onPressed: onToggleObscure,
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: onForgotPassword,
            child: Text(l10n.t('forgotPassword')),
          ),
        ),
      ],
    );
  }
}

class _RegisterForm extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final VoidCallback onToggleObscure;

  const _RegisterForm({
    super.key,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.obscurePassword,
    required this.onToggleObscure,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: nameController,
          decoration: InputDecoration(
            labelText: l10n.t('displayName'),
            prefixIcon: Icon(Icons.person_outline_rounded, color: TuneAITheme.textSecondary),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: l10n.t('emailOrPhone'),
            prefixIcon: Icon(Icons.alternate_email_rounded, color: TuneAITheme.textSecondary),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: passwordController,
          obscureText: obscurePassword,
          decoration: InputDecoration(
            labelText: l10n.t('passwordMinSixLabel'),
            prefixIcon: Icon(Icons.lock_outline_rounded, color: TuneAITheme.textSecondary),
            suffixIcon: IconButton(
              icon: Icon(
                obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: TuneAITheme.textSecondary,
              ),
              onPressed: onToggleObscure,
            ),
          ),
        ),
      ],
    );
  }
}

class _SocialIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SocialIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      button: true,
      label: '$label — ${l10n.t('comingSoon')}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: TuneAITheme.surfaceMuted,
                shape: BoxShape.circle,
                border: Border.all(color: TuneAITheme.border),
              ),
              child: Icon(icon, color: TuneAITheme.textSecondary, size: 28),
            ),
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: TuneAITheme.warning,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.t('soonBadge'),
                  style: GoogleFonts.outfit(
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
