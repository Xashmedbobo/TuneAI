import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../widgets/ui_kit.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  int _segmentIndex = 0;

  final _loginEmailController = TextEditingController(
    text: kDebugMode ? 'dev@tuneai.local' : '',
  );
  final _loginPasswordController = TextEditingController(
    text: kDebugMode ? 'Admin123!' : '',
  );

  final _regNameController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPasswordController = TextEditingController();

  bool _obscureLoginPassword = true;
  bool _obscureRegPassword = true;

  @override
  void dispose() {
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _regNameController.dispose();
    _regEmailController.dispose();
    _regPasswordController.dispose();
    super.dispose();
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

  void _showComingSoon() {
    _showToast(context.l10n.t('comingSoon'));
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
              if (kDebugMode && isLogin) ...[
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
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _SocialIconButton(
                    icon: Icons.g_mobiledata_rounded,
                    label: l10n.t('google'),
                    onTap: _showComingSoon,
                  ),
                  const SizedBox(width: 16),
                  _SocialIconButton(
                    icon: Icons.apple,
                    label: l10n.t('apple'),
                    onTap: _showComingSoon,
                  ),
                  const SizedBox(width: 16),
                  _SocialIconButton(
                    icon: Icons.send_rounded,
                    label: l10n.t('telegram'),
                    onTap: _showComingSoon,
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

  const _LoginForm({
    super.key,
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
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: l10n.t('emailOrPhone'),
            prefixIcon: const Icon(Icons.alternate_email_rounded, color: TuneAITheme.textSecondary),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: passwordController,
          obscureText: obscurePassword,
          decoration: InputDecoration(
            labelText: l10n.t('password'),
            prefixIcon: const Icon(Icons.lock_outline_rounded, color: TuneAITheme.textSecondary),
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
            prefixIcon: const Icon(Icons.person_outline_rounded, color: TuneAITheme.textSecondary),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: l10n.t('emailOrPhone'),
            prefixIcon: const Icon(Icons.alternate_email_rounded, color: TuneAITheme.textSecondary),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: passwordController,
          obscureText: obscurePassword,
          decoration: InputDecoration(
            labelText: l10n.t('passwordMinSixLabel'),
            prefixIcon: const Icon(Icons.lock_outline_rounded, color: TuneAITheme.textSecondary),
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
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: TuneAITheme.surface,
            shape: BoxShape.circle,
            border: Border.all(color: TuneAITheme.border),
            boxShadow: TuneAITheme.cardShadow,
          ),
          child: Icon(icon, color: TuneAITheme.textPrimary, size: 28),
        ),
      ),
    );
  }
}
