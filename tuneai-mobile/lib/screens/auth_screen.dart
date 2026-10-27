import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Login Controllers
  final _loginEmailController = TextEditingController(text: 'dev@tuneai.app');
  final _loginPasswordController = TextEditingController(text: 'DemoUser123!');

  // Register Controllers
  final _regNameController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPasswordController = TextEditingController();

  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _regNameController.dispose();
    _regEmailController.dispose();
    _regPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final email = _loginEmailController.text.trim();
    final password = _loginPasswordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showToast('Please enter your email and password.');
      return;
    }

    final auth = context.read<AuthProvider>();
    final success = await auth.login(email, password);

    if (success && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else if (mounted) {
      _showToast(auth.errorMessage ?? 'Login failed.');
    }
  }

  Future<void> _handleRegister() async {
    final name = _regNameController.text.trim();
    final email = _regEmailController.text.trim();
    final password = _regPasswordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      _showToast('Please complete all registration fields.');
      return;
    }

    if (password.length < 6) {
      _showToast('Password must be at least 6 characters.');
      return;
    }

    final auth = context.read<AuthProvider>();
    final success = await auth.register(email, password, name);

    if (success && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else if (mounted) {
      _showToast(auth.errorMessage ?? 'Registration failed.');
    }
  }

  void _showToast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: TuneAITheme.surfaceElevated),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isLoading = auth.status == AuthStatus.loading;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              // Brand header
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: TuneAITheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: TuneAITheme.accentCyan, width: 1.5),
                    ),
                    child: const Icon(Icons.speed, color: TuneAITheme.accentCyan, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    TuneAIConstants.appName,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'AI-Powered Automotive Tuning Studio',
                style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 28),

              // Tab Selector
              Container(
                decoration: BoxDecoration(
                  color: TuneAITheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicatorColor: TuneAITheme.accentCyan,
                  indicatorWeight: 3,
                  labelColor: TuneAITheme.accentCyan,
                  unselectedLabelColor: TuneAITheme.textSecondary,
                  tabs: const [
                    Tab(text: 'LOGIN'),
                    Tab(text: 'REGISTER'),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                height: 380,
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // Login View
                    Column(
                      children: [
                        TextField(
                          controller: _loginEmailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email Address',
                            prefixIcon: Icon(Icons.email_outlined, color: TuneAITheme.textSecondary),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _loginPasswordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline, color: TuneAITheme.textSecondary),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: TuneAITheme.textSecondary),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: isLoading ? null : _handleLogin,
                            child: isLoading
                                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                                : const Text('LOGIN TO STUDIO'),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Test Credentials Pre-filled: dev@tuneai.app',
                          style: TextStyle(color: TuneAITheme.accentAmber, fontSize: 12),
                        ),
                      ],
                    ),

                    // Register View
                    Column(
                      children: [
                        TextField(
                          controller: _regNameController,
                          decoration: const InputDecoration(
                            labelText: 'Driver / Display Name',
                            prefixIcon: Icon(Icons.person_outline, color: TuneAITheme.textSecondary),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _regEmailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email Address',
                            prefixIcon: Icon(Icons.email_outlined, color: TuneAITheme.textSecondary),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _regPasswordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Password (min. 6 characters)',
                            prefixIcon: const Icon(Icons.lock_outline, color: TuneAITheme.textSecondary),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: TuneAITheme.textSecondary),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: isLoading ? null : _handleRegister,
                            child: isLoading
                                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                                : const Text('CREATE ACCOUNT (+10 FREE CREDITS)'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
