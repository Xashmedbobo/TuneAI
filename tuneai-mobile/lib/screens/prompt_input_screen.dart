import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/tuning_provider.dart';
import '../widgets/ui_kit.dart';

class PromptInputScreen extends StatefulWidget {
  const PromptInputScreen({super.key});

  @override
  State<PromptInputScreen> createState() => _PromptInputScreenState();
}

class _PromptInputScreenState extends State<PromptInputScreen> {
  late TextEditingController _controller;

  final List<String> _quickPrompts = [
    'Make it more aggressive',
    'Add carbon fiber parts',
    'Lower the car',
    'Deep dish forged wheels',
    'Matte black finish',
    'Track-ready aero package',
    'Premium luxury details',
    'Wet street night reflections',
  ];

  @override
  void initState() {
    super.initState();
    final tuning = context.read<TuningProvider>();
    _controller = TextEditingController(text: tuning.customPrompt);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _appendPrompt(String prompt) {
    final current = _controller.text.trim();
    if (current.isEmpty) {
      _controller.text = prompt;
    } else if (!current.toLowerCase().contains(prompt.toLowerCase())) {
      _controller.text = '$current, $prompt';
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TuneAITheme.background,
      appBar: AppBar(
        title: Text('Custom prompt', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Describe your vision',
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: TuneAITheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Optional details help the AI nail paint, wheels, stance, and lighting.',
                    style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  SoftCard(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
                    child: TextField(
                      controller: _controller,
                      maxLines: 8,
                      decoration: InputDecoration(
                        hintText:
                            'e.g. Lowered stance, carbon front lip, bronze wheels, subtle widebody…',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: const EdgeInsets.all(14),
                        hintStyle: GoogleFonts.outfit(color: TuneAITheme.textTertiary),
                      ),
                      style: GoogleFonts.outfit(fontSize: 15, height: 1.45),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SectionTitle(title: 'Quick prompts'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _quickPrompts.map((prompt) {
                      return ActionChip(
                        backgroundColor: TuneAITheme.surface,
                        side: const BorderSide(color: TuneAITheme.border),
                        label: Text(
                          prompt,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: TuneAITheme.textPrimary,
                          ),
                        ),
                        onPressed: () => _appendPrompt(prompt),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: BoxDecoration(
              color: TuneAITheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: PrimaryButton(
                label: 'Save',
                icon: Icons.check_rounded,
                onPressed: () {
                  context.read<TuningProvider>().setCustomPrompt(_controller.text.trim());
                  Navigator.of(context).pop();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
