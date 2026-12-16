import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:flutter/services.dart';

import '../services/craft_draft_store.dart';
import '../widgets/craft_document_tile.dart';
import 'craft_pdf_screen.dart';
import 'cv_form_screen.dart';

class CraftMyCvsWorkspace extends StatefulWidget {
  const CraftMyCvsWorkspace({super.key, this.uid});
  final String? uid;
  @override
  State<CraftMyCvsWorkspace> createState() => _CraftMyCvsWorkspaceState();
}

class _CraftMyCvsWorkspaceState extends State<CraftMyCvsWorkspace> {
  late Future<CraftDraft?> _draft;
  final _hero = Object();

  @override
  void initState() {
    super.initState();
    _draft = CraftDraftStore.read(uid: widget.uid);
    CraftDraftStore.revision.addListener(_refresh);
  }

  void _refresh() =>
      setState(() => _draft = CraftDraftStore.read(uid: widget.uid));

  @override
  void dispose() {
    CraftDraftStore.revision.removeListener(_refresh);
    super.dispose();
  }

  void _open(CraftDraft draft) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => CraftPdfScreen(
          uid: widget.uid,
          cv: draft.cv,
          paperTransition: _hero,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final type = theme.textTheme;
    return FutureBuilder<CraftDraft?>(
      future: _draft,
      builder: (context, snapshot) {
        final draft = snapshot.data;
        final loading =
            snapshot.connectionState == ConnectionState.waiting &&
            draft == null;
        final status = loading
            ? 'Looking for your draft…'
            : snapshot.hasError
            ? 'Your draft couldn’t be opened.'
            : draft == null
            ? (widget.uid == null ? 'No CVs yet' : 'No local draft')
            : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _GentleEntrance(
              child: Text(
                'Your CVs on this device.',
                style: type.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (status != null)
              _GentleEntrance(
                key: ValueKey(status),
                delay: .12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (loading)
                          const CupertinoActivityIndicator()
                        else
                          Icon(CupertinoIcons.doc_text, color: colors.primary),
                        const SizedBox(height: 10),
                        Text(
                          status,
                          style: type.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (!loading)
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: snapshot.hasError
                                ? _refresh
                                : () => CvFormScreen.openLocal(
                                    context,
                                    uid: widget.uid,
                                  ),
                            child: Text(
                              snapshot.hasError ? 'Try again' : 'Start a CV',
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              )
            else if (draft != null)
              _GentleEntrance(
                key: const ValueKey('saved-draft'),
                delay: .12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: colors.outline.withValues(alpha: .18),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CupertinoButton(
                        padding: const EdgeInsets.all(15),
                        onPressed: () => _open(draft),
                        child: Row(
                          children: [
                            Hero(tag: _hero, child: const CraftDocumentPaper()),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'LOCAL DRAFT',
                                    style: type.labelSmall?.copyWith(
                                      color: colors.primary,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.25,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    draft.cv.fullName.trim().isEmpty
                                        ? 'Untitled CV'
                                        : '${draft.cv.fullName.trim()} · CV',
                                    style: type.titleLarge?.copyWith(
                                      color: colors.onSurface,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Preview CV',
                                    style: type.bodyMedium?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              CupertinoIcons.chevron_right,
                              size: 15,
                              color: colors.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: .5,
                        margin: const EdgeInsets.symmetric(horizontal: 15),
                        color: colors.outline.withValues(alpha: .35),
                      ),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 11,
                        ),
                        onPressed: () =>
                            CvFormScreen.openLocal(context, uid: widget.uid),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.pencil,
                              size: 18,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Resume editing',
                                style: TextStyle(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (draft != null) ...[
              const SizedBox(height: 14),
              _GentleEntrance(
                delay: .26,
                child: Text(
                  'Your draft is saved on this device while you work.',
                  style: type.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _GentleEntrance extends StatelessWidget {
  const _GentleEntrance({super.key, this.delay = 0, required this.child});
  final double delay;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 330),
      curve: Interval(delay, 1, curve: Curves.easeOutCubic),
      builder: (_, value, content) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - value)),
          child: content,
        ),
      ),
      child: child,
    );
  }
}
