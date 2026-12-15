import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:printing/printing.dart';

import '../models/craft_sample_cv.dart';
import '../services/pdf_service.dart';
import '../widgets/craft_brand.dart';
import '../widgets/craft_document_tile.dart';
import '../widgets/craft_template_picker.dart';

class CraftTemplateGallery extends StatefulWidget {
  const CraftTemplateGallery({super.key, required this.onOpen, this.thumbnail});
  final ValueChanged<String> onOpen;
  final Future<Uint8List> Function(String)? thumbnail;

  @override
  State<CraftTemplateGallery> createState() => _CraftTemplateGalleryState();
}

class _CraftTemplateGalleryState extends State<CraftTemplateGallery> {
  final _pages = PageController(viewportFraction: .82);
  final _renders = <String, Future<Uint8List>>{};
  int _active = 0;
  static const _details = [
    'A familiar single-column layout with clear headings.',
    'A confident profile header with a touch of color.',
    'An understated layout that puts your words first.',
  ];
  final _ids = craftTemplates.keys.toList(growable: false);

  Future<Uint8List> _load(String id) => _renders.putIfAbsent(id, () async {
    if (widget.thumbnail != null) return widget.thumbnail!(id);
    final bytes = await PdfService.generatePdfFromCv(
      craftSampleCv,
      templateId: id,
    );
    final page = await Printing.raster(bytes, dpi: 62, pages: const [0]).first;
    return page.toPng();
  });

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _move(int index) {
    if (index < 0 || index >= _ids.length || !_pages.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(index);
    } else {
      _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 250);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Find your layout.',
          style: type.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -.45,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          'Same example CV, three ways to present it.',
          style: type.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, size) {
            final height = math.min(
              330.0,
              math.max(208.0, size.maxWidth * .70),
            );
            return SizedBox(
              height: height,
              child: PageView.builder(
                controller: _pages,
                itemCount: _ids.length,
                onPageChanged: (index) {
                  setState(() => _active = index);
                  HapticFeedback.selectionClick();
                },
                itemBuilder: (context, index) {
                  final id = _ids[index];
                  final widths = math.min(
                    (height - 34.0) * .707,
                    size.maxWidth * .54,
                  );
                  final tints = [
                    colors.primary.withValues(alpha: .13),
                    const Color(0xFF79A8F5).withValues(alpha: .17),
                    colors.outline.withValues(alpha: .13),
                  ];
                  final art = FutureBuilder<Uint8List>(
                    future: _load(id),
                    builder: (context, snapshot) => CraftDocumentPaper(
                      width: widths,
                      image: snapshot.hasData
                          ? Image.memory(
                              snapshot.data!,
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                            )
                          : null,
                    ),
                  );
                  final card = Semantics(
                    button: true,
                    selected: index == _active,
                    excludeSemantics: true,
                    onTap: () =>
                        index == _active ? widget.onOpen(id) : _move(index),
                    label: '${craftTemplates[id]} template',
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 5,
                      ),
                      onPressed: () =>
                          index == _active ? widget.onOpen(id) : _move(index),
                      child: AnimatedContainer(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          color: tints[index],
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: index == _active
                                ? colors.primary.withValues(alpha: .5)
                                : colors.outline.withValues(alpha: .18),
                          ),
                        ),
                        child: Center(child: art),
                      ),
                    ),
                  );
                  return TweenAnimationBuilder<double>(
                    key: ValueKey(id),
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: reduce
                        ? Duration.zero
                        : const Duration(milliseconds: 330),
                    curve: Interval(index * .12, 1, curve: Curves.easeOutCubic),
                    builder: (_, entrance, child) => Opacity(
                      opacity: entrance,
                      child: Transform.translate(
                        offset: Offset(0, (1 - entrance) * 8),
                        child: child,
                      ),
                    ),
                    child: AnimatedBuilder(
                      animation: _pages,
                      builder: (_, child) {
                        final page =
                            _pages.hasClients &&
                                _pages.position.hasContentDimensions
                            ? _pages.page ?? _active.toDouble()
                            : _active.toDouble();
                        final offset = (page - index).abs().clamp(0.0, 1.0);
                        return Transform.scale(
                          scale: reduce ? 1 : 1 - .07 * offset,
                          child: child,
                        );
                      },
                      child: card,
                    ),
                  );
                },
              ),
            );
          },
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(
              child: Text(
                craftTemplates[_ids[_active]]!,
                style: type.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.onSurface,
                ),
              ),
            ),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              onPressed: _active == 0 ? null : () => _move(_active - 1),
              child: const Icon(
                CupertinoIcons.chevron_left,
                size: 18,
                semanticLabel: 'Previous template',
              ),
            ),
            Text(
              '${_active + 1} / ${_ids.length}',
              style: type.labelMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              onPressed: _active == _ids.length - 1
                  ? null
                  : () => _move(_active + 1),
              child: const Icon(
                CupertinoIcons.chevron_right,
                size: 18,
                semanticLabel: 'Next template',
              ),
            ),
          ],
        ),
        Text(
          _details[_active],
          style: type.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        CraftPressResponse(
          child: CupertinoButton.filled(
            onPressed: () => widget.onOpen(_ids[_active]),
            borderRadius: BorderRadius.circular(12),
            child: Text(
              'Preview ${craftTemplates[_ids[_active]]}',
              style: TextStyle(
                color: colors.onPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
