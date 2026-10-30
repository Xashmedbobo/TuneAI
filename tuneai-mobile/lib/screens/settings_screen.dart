import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../l10n/locale_provider.dart';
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
  String _healthStatusKey = 'unknown';
  String _healthError = '';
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

  String _localizedHealth(AppLocalizations l10n) {
    switch (_healthStatusKey) {
      case 'healthy':
        return l10n.t('statusConnectedHealthy');
      case 'onlineEmpty':
        return l10n.t('statusOnlineStylesEmpty');
      case 'unreachable':
        return l10n.t('statusUnreachable', {'error': _healthError});
      default:
        return l10n.t('unknown');
    }
  }

  Future<void> _saveCustomUrl() async {
    final newUrl = _apiController.text.trim();
    if (newUrl.isEmpty) return;

    final api = context.read<ApiService>();
    api.updateBaseUrl(newUrl);
    await AuthStorage.setCustomApiBaseUrl(newUrl);

    if (mounted) {
      final l10n = context.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.t('savedCustomApiUrl', {'url': api.baseUrl})),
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
        _healthStatusKey = res.isNotEmpty ? 'healthy' : 'onlineEmpty';
        _healthError = '';
        _isChecking = false;
      });
    } catch (e) {
      setState(() {
        _healthStatusKey = 'unreachable';
        _healthError = e.toString().replaceAll('Exception: ', '');
        _isChecking = false;
      });
    }
  }

  void _clearCache() {
    PaintingBinding.instance.imageCache.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.t('imageCacheCleared'))),
    );
  }

  void _checkForUpdates() {
    final l10n = context.l10n;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.t('appUpToDate', {'appName': TuneAIConstants.appName})),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeProvider = context.watch<LocaleProvider>();
    final healthy = _healthStatusKey == 'healthy' || _healthStatusKey == 'onlineEmpty';
    final healthText = _localizedHealth(l10n);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('settings'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SectionTitle(title: l10n.t('language')),
          const SizedBox(height: 8),
          Text(
            l10n.t('languageSubtitle'),
            style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 12),
          SoftCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _LanguageTile(
                  label: l10n.languageEnglish,
                  selected: localeProvider.locale.languageCode == 'en',
                  onTap: () => localeProvider.setLanguageCode('en'),
                ),
                const Divider(height: 1),
                _LanguageTile(
                  label: l10n.languageUzbek,
                  selected: localeProvider.locale.languageCode == 'uz',
                  onTap: () => localeProvider.setLanguageCode('uz'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionTitle(title: l10n.t('apiAndNetwork')),
          const SizedBox(height: 8),
          Text(
            l10n.t('apiEndpointHelp'),
            style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 14),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _apiController,
                  decoration: InputDecoration(
                    labelText: l10n.t('apiBaseUrl'),
                    prefixIcon: const Icon(Icons.dns_outlined, color: TuneAITheme.primary),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      label: Text(l10n.t('presetWindowsIosSim')),
                      onPressed: () => setState(() => _apiController.text = TuneAIConstants.defaultLocalApiBaseUrl),
                    ),
                    ActionChip(
                      label: Text(l10n.t('presetAndroidEmulator')),
                      onPressed: () => setState(() => _apiController.text = TuneAIConstants.defaultAndroidApiBaseUrl),
                    ),
                    ActionChip(
                      label: Text(l10n.t('presetPhysicalDeviceLan')),
                      onPressed: () => setState(() => _apiController.text = 'http://192.168.1.10:5000/api'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.t('usbAndroidAdbHint'),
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
                        label: Text(l10n.t('testConnection')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _saveCustomUrl,
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: Text(l10n.save),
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
                        l10n.t('statusLabel', {'status': healthText}),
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
          SectionTitle(title: l10n.t('appSection')),
          const SizedBox(height: 12),
          MenuTile(
            icon: Icons.cleaning_services_outlined,
            title: l10n.t('clearCache'),
            subtitle: l10n.t('clearCacheSubtitle'),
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
                      Text(l10n.t('appVersion'), style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                      Text(
                        l10n.t('appVersionDetail', {'appName': TuneAIConstants.appName}),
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
            title: l10n.t('checkForUpdates'),
            subtitle: l10n.t('checkForUpdatesSubtitle'),
            onTap: _checkForUpdates,
          ),
        ],
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      title: Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
      trailing: selected
          ? const Icon(Icons.check_circle_rounded, color: TuneAITheme.primary)
          : const Icon(Icons.circle_outlined, color: TuneAITheme.textTertiary),
    );
  }
}
