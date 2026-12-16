import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme, ColorScheme;
import 'package:flutter/services.dart';

import '../services/craft_draft_store.dart';

const _mint = Color(0xFF64F2D6);
const _ink = Color(0xFF0A1C2C);
const _onHero = Color(0xFFF2FAFA);

class CraftHomeWorkspace extends StatefulWidget {
  const CraftHomeWorkspace({
    super.key,
    this.uid,
    required this.onDraft,
    required this.onExample,
    required this.onTemplates,
  });
  final String? uid;
  final VoidCallback onDraft, onExample, onTemplates;
  @override
  State<CraftHomeWorkspace> createState() => _CraftHomeWorkspaceState();
}

class _CraftHomeWorkspaceState extends State<CraftHomeWorkspace> {
  late Future<CraftDraft?> _draft;
  Timer? _dismiss;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _draft = CraftDraftStore.read(uid: widget.uid);
    CraftDraftStore.revision.addListener(_refresh);
  }

  void _refresh() {
    _dismiss?.cancel();
    setState(() {
      _draft = CraftDraftStore.read(uid: widget.uid);
      _saved = true;
    });
    _dismiss = Timer(const Duration(milliseconds: 1900), () {
      if (mounted) setState(() => _saved = false);
    });
  }

  @override
  void dispose() {
    _dismiss?.cancel();
    CraftDraftStore.revision.removeListener(_refresh);
    super.dispose();
  }

  double _progress(CraftDraft? draft) {
    if (draft == null) return 0;
    final cv = draft.cv;
    final filled = [
      cv.fullName.trim().isNotEmpty && cv.email.trim().isNotEmpty,
      cv.workExperience.isNotEmpty,
      cv.education.isNotEmpty,
      cv.skills.isNotEmpty,
    ].where((value) => value).length;
    return filled / 4;
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 240);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FutureBuilder<CraftDraft?>(
          future: _draft,
          builder: (context, snapshot) {
            final draft = snapshot.data;
            final loading =
                snapshot.connectionState == ConnectionState.waiting &&
                draft == null;
            final error = snapshot.hasError;
            const sections = [
              'Contact details',
              'Experience',
              'Education',
              'Skills',
            ];
            final step = draft?.step ?? 0;
            final title = error
                ? 'Draft unavailable'
                : loading
                ? 'Your CV'
                : draft == null
                ? 'Build your first CV'
                : 'Pick up where you left off';
            final caption = error
                ? 'Couldn’t open your saved draft.'
                : loading
                ? 'Checking for a draft…'
                : draft == null
                ? 'Start with your contact details. Add projects, volunteering, or jobs when you’re ready.'
                : 'Step ${step + 1} of 4 · ${sections[step]}';
            return DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF10273B), Color(0xFF06443F)],
                ),
                border: Border.all(
                  color: const Color(0xFF7CAFA5).withValues(alpha: .28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: _ink.withValues(alpha: .13),
                    blurRadius: 16,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(17),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            draft == null ? 'GUIDED BUILDER' : 'LOCAL DRAFT',
                            style: type.labelSmall?.copyWith(
                              color: _mint,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        ExcludeSemantics(
                          excluding: !_saved,
                          child: AnimatedSlide(
                            duration: duration,
                            curve: Curves.easeOutCubic,
                            offset: _saved ? Offset.zero : const Offset(0, .18),
                            child: AnimatedOpacity(
                              duration: duration,
                              opacity: _saved ? 1 : 0,
                              child: Semantics(
                                liveRegion: true,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: _mint.withValues(alpha: .13),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    child: Text(
                                      'Saved ✓',
                                      style: type.labelMedium?.copyWith(
                                        color: _mint,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LayoutBuilder(
                      builder: (context, size) {
                        final copy = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: type.headlineSmall?.copyWith(
                                color: _onHero,
                                fontWeight: FontWeight.w800,
                                height: 1.12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              caption,
                              style: type.bodySmall?.copyWith(
                                color: const Color(0xFFC7DDDF),
                                height: 1.35,
                              ),
                            ),
                          ],
                        );
                        if (draft == null || error) return copy;
                        final ring = _CompletionRing(value: _progress(draft));
                        if (size.maxWidth < 244 ||
                            MediaQuery.textScalerOf(context).scale(16) > 25) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [copy, const SizedBox(height: 12), ring],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: copy),
                            const SizedBox(width: 12),
                            ring,
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    if (loading)
                      const Center(
                        child: CupertinoActivityIndicator(color: _mint),
                      )
                    else
                      _WorkspaceButton(
                        onPressed: error
                            ? () {
                                setState(
                                  () => _draft = CraftDraftStore.read(
                                    uid: widget.uid,
                                  ),
                                );
                              }
                            : widget.onDraft,
                        title: error
                            ? 'Try again'
                            : draft == null
                            ? 'Start a CV'
                            : 'Resume draft',
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              _ExploreRow(
                icon: CupertinoIcons.doc_text,
                artwork: _ExampleCvThumbnail(colors: colors),
                title: 'See an example',
                subtitle: 'See what a finished CV can look like.',
                colors: colors,
                onPressed: widget.onExample,
              ),
              Container(
                margin: const EdgeInsets.only(left: 62, right: 14),
                height: .5,
                color: colors.outline.withValues(alpha: .35),
              ),
              _ExploreRow(
                icon: CupertinoIcons.square_grid_2x2,
                title: 'Browse templates',
                subtitle: 'Find a layout that suits you.',
                colors: colors,
                onPressed: widget.onTemplates,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WorkspaceButton extends StatefulWidget {
  const _WorkspaceButton({required this.onPressed, required this.title});
  final VoidCallback onPressed;
  final String title;
  @override
  State<_WorkspaceButton> createState() => _WorkspaceButtonState();
}

class _WorkspaceButtonState extends State<_WorkspaceButton> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: (_) => setState(() => _down = true),
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down && !reduce ? .96 : 1,
        duration: reduce ? Duration.zero : const Duration(milliseconds: 215),
        curve: Curves.easeOutCubic,
        child: CupertinoButton(
          color: _mint,
          pressedOpacity: .86,
          borderRadius: BorderRadius.circular(12),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          onPressed: () {
            HapticFeedback.lightImpact();
            widget.onPressed();
          },
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(CupertinoIcons.arrow_right, color: _ink, size: 19),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompletionRing extends StatelessWidget {
  const _CompletionRing({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    final progress = (value * 100).round();
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'CV sections filled',
      value: '$progress percent',
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: 72,
          child: TweenAnimationBuilder<double>(
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 325),
            curve: Curves.easeOutCubic,
            tween: Tween(begin: 0.0, end: value),
            builder: (context, current, child) => CustomPaint(
              painter: _RingPainter(current),
              child: Center(
                child: Text(
                  '$progress%',
                  maxLines: 1,
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.4),
                  style: const TextStyle(
                    color: _onHero,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.value);
  final double value;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 5;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, line..color = const Color(0xFF517B7B));
    if (value > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        math.pi * 2 * value,
        false,
        line..color = _mint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.value != value;
}

class _ExampleCvThumbnail extends StatelessWidget {
  const _ExampleCvThumbnail({required this.colors});
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 37,
        height: 43,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.outline.withValues(alpha: .5)),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (width, tint) in [
                  (18.0, colors.primary),
                  (24.0, colors.onSurfaceVariant),
                  (20.0, colors.onSurfaceVariant),
                  (23.0, colors.onSurfaceVariant),
                ]) ...[
                  Container(
                    width: width,
                    height: 2,
                    color: tint.withValues(alpha: .75),
                  ),
                  const SizedBox(height: 3),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExploreRow extends StatelessWidget {
  const _ExploreRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.onPressed,
    this.artwork,
  });
  final Widget? artwork;
  final IconData icon;
  final String title, subtitle;
  final ColorScheme colors;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      onPressed: onPressed,
      child: Row(
        children: [
          artwork ??
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: Icon(icon, size: 19, color: colors.primary),
                ),
              ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: type.titleSmall?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: type.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Icon(
            CupertinoIcons.chevron_right,
            size: 14,
            color: colors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
