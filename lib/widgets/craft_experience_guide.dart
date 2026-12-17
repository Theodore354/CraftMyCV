import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'craft_brand.dart';

enum CraftExperienceKind {
  project('School project', 'Built a budget tracker for a class project'),
  volunteer('Volunteering', 'Helped organise sign-in at a community event'),
  sideGig('Side gig', 'Created weekly posts for a local shop');

  const CraftExperienceKind(this.label, this.example);
  final String label;
  final String example;
}

/// Compose only what the applicant supplied, without guessing a title or result.
String composeExperienceBullet({
  required String action,
  String tools = '',
  String result = '',
}) {
  String clean(String value) => value
      .trim()
      .replaceFirst(RegExp(r'^[-•*](?:\s+|$)'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  String sentence(String value) =>
      RegExp(r'[.!?]$').hasMatch(value) ? value : '$value.';
  final task = clean(action);
  if (task.isEmpty) return '';
  final toolText = clean(tools);
  final resultText = clean(result);
  final actionWithTools = toolText.isEmpty
      ? task
      : '${task.replaceFirst(RegExp(r'[.!?]+$'), '')} (using ${toolText.replaceFirst(RegExp(r'[.!?]+$'), '')})';
  return [
    sentence(actionWithTools),
    if (resultText.isNotEmpty) sentence(resultText),
  ].join(' ');
}

Future<String?> showCraftExperienceGuide(BuildContext context) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: Duration(milliseconds: 225),
              reverseDuration: Duration(milliseconds: 185),
            ),
      builder: (_) => const _CraftExperienceGuide(),
    );

class _CraftExperienceGuide extends StatefulWidget {
  const _CraftExperienceGuide();

  @override
  State<_CraftExperienceGuide> createState() => _CraftExperienceGuideState();
}

class _CraftExperienceGuideState extends State<_CraftExperienceGuide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _stageMotion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    value: 1,
  );
  late final Animation<double> _stageOpacity = _stageMotion.drive(
    CurveTween(curve: Curves.easeOutCubic),
  );
  final _form = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _action = TextEditingController();
  final _tools = TextEditingController();
  final _result = TextEditingController();
  final _bullet = TextEditingController();
  CraftExperienceKind? _kind;
  bool _reviewing = false;

  @override
  void dispose() {
    _stageMotion.dispose();
    _scroll.dispose();
    _action.dispose();
    _tools.dispose();
    _result.dispose();
    _bullet.dispose();
    super.dispose();
  }

  void _continue() {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    if (_reviewing) {
      Navigator.pop(context, _bullet.text.trim());
      return;
    }
    _bullet.text = composeExperienceBullet(
      action: _action.text,
      tools: _tools.text,
      result: _result.text,
    );
    _showStage(reviewing: true);
  }

  void _showStage({required bool reviewing}) {
    FocusScope.of(context).unfocus();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() => _reviewing = reviewing);
    if (MediaQuery.disableAnimationsOf(context)) {
      _stageMotion.value = 1;
    } else {
      _stageMotion.forward(from: 0);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    bool required = false,
    int limit = 260,
    int maxLines = 4,
  }) {
    return TextFormField(
      key: ValueKey(label),
      controller: controller,
      minLines: 2,
      maxLines: maxLines,
      inputFormatters: [LengthLimitingTextInputFormatter(limit)],
      decoration: craftFieldDecoration(context, label, hint: hint),
      scrollPadding: const EdgeInsets.all(24),
      validator: required
          ? (value) =>
                value == null || composeExperienceBullet(action: value).isEmpty
                ? 'Enter a short description.'
                : null
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final media = MediaQuery.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * .8),
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: FadeTransition(
                    key: const ValueKey('craft-experience-stage-fade'),
                    opacity: _stageOpacity,
                    child: ListView(
                      controller: _scroll,
                      shrinkWrap: true,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      children: [
                        Text(
                          _reviewing ? 'Step 2 of 2' : 'Step 1 of 2',
                          style: type.labelMedium?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _reviewing
                              ? 'Review your bullet'
                              : 'Build an experience bullet',
                          style: type.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _reviewing
                              ? 'Edit it in your own words. Keep only what is true.'
                              : 'Projects, volunteering and side gigs count. Pick one, then tell us what you did.',
                          style: type.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        if (_reviewing)
                          _field(
                            _bullet,
                            'CV bullet',
                            required: true,
                            limit: 680,
                            maxLines: 7,
                          )
                        else ...[
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              for (final kind in CraftExperienceKind.values)
                                ChoiceChip(
                                  label: Text(kind.label),
                                  selected: _kind == kind,
                                  onSelected: (_) =>
                                      setState(() => _kind = kind),
                                ),
                            ],
                          ),
                          if (_kind != null) ...[
                            const SizedBox(height: 12),
                            _field(
                              _action,
                              'What did you do?',
                              hint: _kind!.example,
                              required: true,
                            ),
                            const SizedBox(height: 12),
                            _field(
                              _tools,
                              'What did you use? (optional)',
                              hint: 'Tools or skills you used',
                              limit: 140,
                            ),
                            const SizedBox(height: 12),
                            _field(
                              _result,
                              'What was the result? (optional)',
                              hint: 'Use only details you can verify',
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                        onPressed: _kind == null ? null : _continue,
                        child: Text(
                          _reviewing ? 'Use this bullet' : 'Preview bullet',
                        ),
                      ),
                      if (_reviewing)
                        TextButton(
                          onPressed: () => _showStage(reviewing: false),
                          child: const Text('Back to answers'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
