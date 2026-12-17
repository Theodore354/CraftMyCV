import 'package:flutter/material.dart';

import '../utils/craft_cv_review.dart';

sealed class CraftReviewChoice {
  const CraftReviewChoice();
}

class CraftReviewPreview extends CraftReviewChoice {
  const CraftReviewPreview();
}

class CraftReviewFix extends CraftReviewChoice {
  const CraftReviewFix(this.issue);
  final CraftReviewIssue issue;
}

Future<CraftReviewChoice?> showCraftCvReview(
  BuildContext context,
  List<CraftReviewIssue> issues,
) => showModalBottomSheet<CraftReviewChoice>(
  context: context,
  useSafeArea: true,
  showDragHandle: true,
  isScrollControlled: true,
  sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: Duration(milliseconds: 225),
          reverseDuration: Duration(milliseconds: 185),
        ),
  builder: (sheet) {
    final text = Theme.of(sheet).textTheme;
    final colors = Theme.of(sheet).colorScheme;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheet).height * .82,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: ListView(
                key: const ValueKey('craft-cv-review-list'),
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                children: [
                  Text(
                    'Review CV',
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    issues.isEmpty
                        ? 'No issues found in the details we checked. Give the PDF a final read before sending.'
                        : 'These suggestions are optional. Tap one to make a change, or go straight to the PDF.',
                    style: text.bodyMedium,
                  ),
                  if (issues.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Material(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < issues.length; i++) ...[
                            if (i > 0) const Divider(height: 1),
                            ListTile(
                              title: Text(issues[i].title),
                              subtitle: Text(issues[i].detail),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.pop(
                                sheet,
                                CraftReviewFix(issues[i]),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
              child: FilledButton(
                onPressed: () =>
                    Navigator.pop(sheet, const CraftReviewPreview()),
                child: const Text('View PDF'),
              ),
            ),
          ],
        ),
      ),
    );
  },
);
