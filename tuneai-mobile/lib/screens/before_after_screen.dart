import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/car_project.dart';
import '../services/api_service.dart';
import '../widgets/authenticated_image.dart';
import '../widgets/ui_kit.dart';

enum _CompareLayout { horizontal, vertical }

enum _CompareMode { slider, toggle }

class BeforeAfterScreen extends StatefulWidget {
  final CarProject project;
  final String generatedImageId;

  const BeforeAfterScreen({
    super.key,
    required this.project,
    required this.generatedImageId,
  });

  @override
  State<BeforeAfterScreen> createState() => _BeforeAfterScreenState();
}

class _BeforeAfterScreenState extends State<BeforeAfterScreen> {
  _CompareMode _mode = _CompareMode.slider;
  _CompareLayout _layout = _CompareLayout.horizontal;
  bool _showAfter = true;
  double _split = 0.5;

  @override
  Widget build(BuildContext context) {
    final apiService = context.read<ApiService>();
    final originalUrl = apiService.getProjectImageUrl(widget.project.id);
    final generatedUrl = apiService.getGeneratedImageUrl(widget.generatedImageId);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Before & After',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: _modeChip('Slider', _CompareMode.slider, Icons.compare),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _modeChip('Toggle', _CompareMode.toggle, Icons.swap_horiz_rounded),
                ),
              ],
            ),
          ),
          if (_mode == _CompareMode.slider) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _layoutChip('Horizontal', _CompareLayout.horizontal, Icons.swap_horiz_rounded),
                  const SizedBox(width: 8),
                  _layoutChip('Vertical', _CompareLayout.vertical, Icons.swap_vert_rounded),
                ],
              ),
            ),
          ],
          if (_mode == _CompareMode.toggle) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: FilterChip(
                      label: const Text('Before'),
                      selected: !_showAfter,
                      onSelected: (v) {
                        if (v) setState(() => _showAfter = false);
                      },
                      selectedColor: TuneAITheme.primarySoft,
                      checkmarkColor: TuneAITheme.primary,
                      labelStyle: GoogleFonts.outfit(
                        fontWeight: FontWeight.w600,
                        color: !_showAfter ? TuneAITheme.primary : TuneAITheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilterChip(
                      label: const Text('After'),
                      selected: _showAfter,
                      onSelected: (v) {
                        if (v) setState(() => _showAfter = true);
                      },
                      selectedColor: TuneAITheme.primarySoft,
                      checkmarkColor: TuneAITheme.primary,
                      labelStyle: GoogleFonts.outfit(
                        fontWeight: FontWeight.w600,
                        color: _showAfter ? TuneAITheme.primary : TuneAITheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SoftCard(
                padding: EdgeInsets.zero,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: _mode == _CompareMode.slider
                      ? _SplitCompareView(
                          layout: _layout,
                          split: _split,
                          onSplitChanged: (v) => setState(() => _split = v),
                          beforeUrl: originalUrl,
                          afterUrl: generatedUrl,
                        )
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            AuthenticatedImage(
                              key: ValueKey(_showAfter ? 'after_$generatedUrl' : 'before_$originalUrl'),
                              imageUrl: _showAfter ? generatedUrl : originalUrl,
                              fit: BoxFit.cover,
                              fallbackLabel: _showAfter ? 'After' : 'Before',
                            ),
                            _imageLabel(_showAfter ? 'After' : 'Before'),
                          ],
                        ),
                ),
              ),
            ),
          ),
          if (_mode == _CompareMode.toggle)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: PrimaryButton(
                label: _showAfter ? 'Show Before' : 'Show After',
                icon: Icons.touch_app_outlined,
                onPressed: () => setState(() => _showAfter = !_showAfter),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Text(
                'Drag the handle to compare original and tuned renders.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }

  Widget _modeChip(String label, _CompareMode mode, IconData icon) {
    final selected = _mode == mode;
    return FilterChip(
      avatar: Icon(icon, size: 18, color: selected ? TuneAITheme.primary : TuneAITheme.textTertiary),
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _mode = mode),
      selectedColor: TuneAITheme.primarySoft,
      checkmarkColor: TuneAITheme.primary,
      labelStyle: GoogleFonts.outfit(
        fontWeight: FontWeight.w600,
        color: selected ? TuneAITheme.primary : TuneAITheme.textSecondary,
      ),
    );
  }

  Widget _layoutChip(String label, _CompareLayout layout, IconData icon) {
    final selected = _layout == layout;
    return Expanded(
      child: FilterChip(
        avatar: Icon(icon, size: 16, color: selected ? TuneAITheme.primary : TuneAITheme.textTertiary),
        label: Text(label, style: GoogleFonts.outfit(fontSize: 12)),
        selected: selected,
        onSelected: (_) => setState(() => _layout = layout),
        selectedColor: TuneAITheme.primarySoft,
        checkmarkColor: TuneAITheme.primary,
      ),
    );
  }

  Widget _imageLabel(String text) {
    return Positioned(
      left: 14,
      bottom: 14,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Text(
          text,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _SplitCompareView extends StatelessWidget {
  final _CompareLayout layout;
  final double split;
  final ValueChanged<double> onSplitChanged;
  final String beforeUrl;
  final String afterUrl;

  const _SplitCompareView({
    required this.layout,
    required this.split,
    required this.onSplitChanged,
    required this.beforeUrl,
    required this.afterUrl,
  });

  @override
  Widget build(BuildContext context) {
    final vertical = layout == _CompareLayout.vertical;

    return LayoutBuilder(
      builder: (context, constraints) {
        final extent = vertical ? constraints.maxHeight : constraints.maxWidth;
        final handlePos = split.clamp(0.08, 0.92) * extent;

        return Stack(
          fit: StackFit.expand,
          children: [
            AuthenticatedImage(
              imageUrl: beforeUrl,
              fit: BoxFit.cover,
              fallbackLabel: 'Before',
            ),
            ClipRect(
              clipper: _FractionClipper(fraction: split, vertical: vertical),
              child: AuthenticatedImage(
                imageUrl: afterUrl,
                fit: BoxFit.cover,
                fallbackLabel: 'After',
              ),
            ),
            Positioned(
              left: vertical ? 0 : handlePos - 1,
              top: vertical ? handlePos - 1 : 0,
              width: vertical ? constraints.maxWidth : 2,
              height: vertical ? 2 : constraints.maxHeight,
              child: Container(color: Colors.white),
            ),
            Positioned(
              left: vertical ? constraints.maxWidth / 2 - 18 : handlePos - 18,
              top: vertical ? handlePos - 18 : constraints.maxHeight / 2 - 18,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: TuneAITheme.primary,
                  shape: BoxShape.circle,
                  boxShadow: TuneAITheme.softShadow,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Icon(
                  vertical ? Icons.unfold_more_rounded : Icons.unfold_more_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
            Positioned(
              left: 12,
              top: 12,
              child: _pill('Before'),
            ),
            Positioned(
              right: 12,
              top: 12,
              child: _pill('After'),
            ),
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragUpdate: vertical
                  ? null
                  : (d) {
                      final box = context.findRenderObject() as RenderBox?;
                      if (box == null) return;
                      final local = box.globalToLocal(d.globalPosition);
                      onSplitChanged((local.dx / box.size.width).clamp(0.08, 0.92));
                    },
              onVerticalDragUpdate: vertical
                  ? (d) {
                      final box = context.findRenderObject() as RenderBox?;
                      if (box == null) return;
                      final local = box.globalToLocal(d.globalPosition);
                      onSplitChanged((local.dy / box.size.height).clamp(0.08, 0.92));
                    }
                  : null,
            ),
          ],
        );
      },
    );
  }

  Widget _pill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11),
      ),
    );
  }
}

class _FractionClipper extends CustomClipper<Rect> {
  final double fraction;
  final bool vertical;

  _FractionClipper({required this.fraction, required this.vertical});

  @override
  Rect getClip(Size size) {
    if (vertical) {
      return Rect.fromLTWH(0, 0, size.width, size.height * fraction);
    }
    return Rect.fromLTWH(0, 0, size.width * fraction, size.height);
  }

  @override
  bool shouldReclip(covariant _FractionClipper oldClipper) {
    return oldClipper.fraction != fraction || oldClipper.vertical != vertical;
  }
}
