import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/tuning_provider.dart';

class PromptInputScreen extends StatefulWidget {
  const PromptInputScreen({super.key});

  @override
  State<PromptInputScreen> createState() => _PromptInputScreenState();
}

class _PromptInputScreenState extends State<PromptInputScreen> {
  late TextEditingController _controller;

  final List<String> _quickTags = [
    'Deep dish bronze wheels',
    'Midnight purple metallic paint',
    'Low aggressive stance',
    'Exposed carbon fiber hood',
    'Yellow tinted headlights',
    'Titanium dual exhaust tips',
    'Neo-Tokyo wet rain reflections',
    'Matte satin black wrap',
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

  void _appendTag(String tag) {
    final current = _controller.text.trim();
    if (current.isEmpty) {
      _controller.text = tag;
    } else if (!current.contains(tag)) {
      _controller.text = '$current, $tag';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Custom AI Vision Prompt'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Describe Your Tuning Vision',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Be specific about paint finishes, wheel designs, ride height, and environmental lighting.',
              style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: 'e.g. Lowered stance on 3-piece forged wheels, exposed carbon fiber front lip, smoked taillights, dark aesthetic...',
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Quick Automotive Descriptors (Tap to add)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickTags.map((tag) {
                return ActionChip(
                  backgroundColor: TuneAITheme.surfaceElevated,
                  label: Text(tag, style: const TextStyle(fontSize: 12, color: Colors.white)),
                  onPressed: () => _appendTag(tag),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  context.read<TuningProvider>().setCustomPrompt(_controller.text.trim());
                  Navigator.of(context).pop();
                },
                child: const Text('SAVE PROMPT INSTRUCTIONS'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
