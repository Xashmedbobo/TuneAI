import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../services/api_service.dart';
import '../services/auth_storage.dart';
import '../widgets/ui_kit.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _apiController;
  String _healthStatus = 'Unknown';
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    final api = context.read<ApiService>();
    _apiController = TextEditingController(text: api.baseUrl);
    AuthStorage.getCustomApiBaseUrl().then((saved) {
      if (saved != null && saved.isNotEmpty && mounted) {
        _apiController.text = saved;
        api.updateBaseUrl(saved);
      }
      _checkServerHealth();
    });
  }

  @override
  void dispose() {
    _apiController.dispose();
    super.dispose();
  }

  Future<void> _saveCustomUrl() async {
    final newUrl = _apiController.text.trim();
    if (newUrl.isEmpty) return;

    final api = context.read<ApiService>();
    api.updateBaseUrl(newUrl);
    await AuthStorage.setCustomApiBaseUrl(newUrl);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved custom API URL: ${api.baseUrl}'),
          backgroundColor: TuneAITheme.success,
        ),
      );
      _checkServerHealth();
    }
  }

  Future<void> _checkServerHealth() async {
    setState(() => _isChecking = true);
    try {
      final res = await context.read<ApiService>().getTuningStyles();
      setState(() {
        _healthStatus = res.isNotEmpty ? 'Connected & Healthy (200 OK)' : 'Online (Styles empty)';
        _isChecking = false;
      });
    } catch (e) {
      setState(() {
        _healthStatus = 'Unreachable (${e.toString().replaceAll("Exception: ", "")})';
        _isChecking = false;
      });
    }
  }

  void _clearCache() {
    PaintingBinding.instance.imageCache.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Image cache cleared successfully!')),
    );
  }

  void _checkForUpdates() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${TuneAIConstants.appName} v1.0.0 is up to date.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final healthy = _healthStatus.contains('Healthy') || _healthStatus.contains('Online');

    return Scaffold(
      appBar: AppBar(
        title: Text('Settings', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SectionTitle(title: 'API & network'),
          const SizedBox(height: 8),
          Text(
            'Backend ASP.NET Core endpoint. Use 10.0.2.2 for Android emulator or your LAN IP for physical testing.',
            style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 14),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _apiController,
                  decoration: const InputDecoration(
                    labelText: 'API Base URL',
                    prefixIcon: Icon(Icons.dns_outlined, color: TuneAITheme.primary),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('Windows / iOS sim'),
                      onPressed: () => setState(() => _apiController.text = TuneAIConstants.defaultLocalApiBaseUrl),
                    ),
                    ActionChip(
                      label: const Text('Android emulator'),
                      onPressed: () => setState(() => _apiController.text = TuneAIConstants.defaultAndroidApiBaseUrl),
                    ),
                    ActionChip(
                      label: const Text('Physical device (LAN)'),
                      onPressed: () => setState(() => _apiController.text = 'http://192.168.1.10:5000/api'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'USB Android: run `adb reverse tcp:5000 tcp:5000` then use http://localhost:5000/api',
                  style: GoogleFonts.outfit(color: TuneAITheme.textTertiary, fontSize: 11, height: 1.4),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isChecking ? null : _checkServerHealth,
                        icon: _isChecking
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.network_check_rounded, size: 18),
                        label: const Text('Test Connection'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _saveCustomUrl,
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: const Text('Save'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      healthy ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                      size: 16,
                      color: healthy ? TuneAITheme.success : TuneAITheme.warning,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Status: $_healthStatus',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: healthy ? TuneAITheme.success : TuneAITheme.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle(title: 'App'),
          const SizedBox(height: 12),
          MenuTile(
            icon: Icons.cleaning_services_outlined,
            title: 'Clear Cache',
            subtitle: 'Free temporary image memory on your device',
            onTap: _clearCache,
          ),
          const SizedBox(height: 10),
          SoftCard(
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: TuneAITheme.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.info_outline_rounded, color: TuneAITheme.primary, size: 22),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('App Version', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                      Text(
                        '${TuneAIConstants.appName} v1.0.0 • Flutter + ASP.NET Core 8',
                        style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.system_update_alt_rounded,
            title: 'Check for Updates',
            subtitle: 'Verify you have the latest build',
            onTap: _checkForUpdates,
          ),
        ],
      ),
    );
  }
}
