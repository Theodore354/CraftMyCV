import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart'
    show InkWell, Theme, showModalBottomSheet;

const craftTemplates = {
  'default': 'Classic',
  'modern_cv': 'Modern',
  'minimal_cv': 'Minimal',
};

Future<String?> pickCraftTemplate(
  BuildContext context, {
  required String selected,
  required Future<Uint8List> Function(String) thumbnail,
}) => showModalBottomSheet<String>(
  context: context,
  useRootNavigator: true,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => CraftTemplatePicker(selected: selected, thumbnail: thumbnail),
);

class CraftTemplatePicker extends StatefulWidget {
  const CraftTemplatePicker({
    super.key,
    required this.selected,
    required this.thumbnail,
  });
  final String selected;
  final Future<Uint8List> Function(String) thumbnail;
  @override
  State<CraftTemplatePicker> createState() => _CraftTemplatePickerState();
}

class _CraftTemplatePickerState extends State<CraftTemplatePicker> {
  late String _selected = widget.selected;
  late final _images = {
    for (final id in craftTemplates.keys) id: widget.thumbnail(id),
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final type = Theme.of(context).textTheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Choose a template',
              style: type.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Same example CV, three layouts.',
              style: type.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, limits) {
                final fits =
                    limits.maxWidth >= 290 &&
                    MediaQuery.textScalerOf(context).scale(14) <= 20;
                final width = fits
                    ? (limits.maxWidth - 16) / 3
                    : limits.maxWidth;
                return Wrap(
                  spacing: 8,
                  runSpacing: 10,
                  children: [
                    for (final option in craftTemplates.entries)
                      SizedBox(
                        width: width,
                        child: Semantics(
                          selected: _selected == option.key,
                          button: true,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _selected = option.key),
                            child: AnimatedContainer(
                              duration: duration,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: _selected == option.key
                                    ? colors.primary.withValues(alpha: .10)
                                    : colors.surface,
                                border: Border.all(
                                  color: _selected == option.key
                                      ? colors.primary
                                      : colors.outline.withValues(alpha: .35),
                                  width: 2,
                                ),
                              ),
                              child: Column(
                                children: [
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxHeight: fits ? 155 : 132,
                                    ),
                                    child: AspectRatio(
                                      aspectRatio: .707,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(3),
                                        child: ColoredBox(
                                          color: const Color(0xFFFFFFFF),
                                          child: FutureBuilder<Uint8List>(
                                            future: _images[option.key],
                                            builder: (_, state) => state.hasData
                                                ? Image.memory(
                                                    state.data!,
                                                    fit: BoxFit.contain,
                                                    excludeFromSemantics: true,
                                                  )
                                                : Center(
                                                    child: state.hasError
                                                        ? Icon(
                                                            CupertinoIcons
                                                                .doc_text,
                                                            color:
                                                                colors.primary,
                                                          )
                                                        : const CupertinoActivityIndicator(),
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Text(
                                    option.value,
                                    textAlign: TextAlign.center,
                                    style: type.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  if (_selected == option.key)
                                    Icon(
                                      CupertinoIcons.check_mark_circled_solid,
                                      color: colors.primary,
                                      size: 18,
                                    )
                                  else
                                    const SizedBox(height: 18),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            CupertinoButton.filled(
              borderRadius: BorderRadius.circular(12),
              onPressed: () => Navigator.of(context).pop(_selected),
              child: Text(
                'Use ${craftTemplates[_selected]}',
                style: TextStyle(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
