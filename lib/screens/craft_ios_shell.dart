import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:flutter/services.dart';

import '../models/craft_sample_cv.dart';
import '../widgets/craft_brand.dart';
import '../widgets/craft_home_workspace.dart';
import 'craft_pdf_screen.dart';
import 'craft_my_cvs_workspace.dart';
import 'craft_template_gallery.dart';
import 'cv_form_screen.dart';

class CraftIosShell extends StatelessWidget {
  const CraftIosShell({super.key, this.onGuestSignIn});
  final VoidCallback? onGuestSignIn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return CupertinoTheme(
      data: CupertinoThemeData(
        brightness: theme.brightness,
        primaryColor: colors.primary,
        primaryContrastingColor: colors.onPrimary,
        scaffoldBackgroundColor: theme.scaffoldBackgroundColor,
        barBackgroundColor: colors.surface.withValues(alpha: .94),
      ),
      child: _CraftAnimatedTabs(onGuestSignIn: onGuestSignIn),
    );
  }
}

class _CraftAnimatedTabs extends StatefulWidget {
  const _CraftAnimatedTabs({required this.onGuestSignIn});
  final VoidCallback? onGuestSignIn;

  @override
  State<_CraftAnimatedTabs> createState() => _CraftAnimatedTabsState();
}

class _CraftAnimatedTabsState extends State<_CraftAnimatedTabs> {
  final _controller = CupertinoTabController();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);
    const tabs = [
      ('Home', CupertinoIcons.house),
      ('My CVs', CupertinoIcons.doc_on_doc),
      ('Templates', CupertinoIcons.square_grid_2x2),
    ];
    return CupertinoTabScaffold(
      controller: _controller,
      backgroundColor: theme.scaffoldBackgroundColor,
      tabBar: CupertinoTabBar(
        activeColor: colors.primary,
        inactiveColor: colors.onSurfaceVariant,
        onTap: (_) => HapticFeedback.selectionClick(),
        items: [
          for (final (i, tab) in tabs.indexed)
            BottomNavigationBarItem(
              label: tab.$1,
              icon: AnimatedBuilder(
                animation: _controller,
                builder: (_, icon) => AnimatedScale(
                  scale: _controller.index == i ? 1 : .88,
                  duration: duration,
                  curve: Curves.easeOut,
                  child: icon,
                ),
                child: Icon(tab.$2),
              ),
            ),
        ],
      ),
      tabBuilder: (_, index) => CupertinoTabView(
        builder: (_) => _CraftTab(
          index: index,
          onTemplates: () => _controller.index = 2,
          onGuestSignIn: widget.onGuestSignIn,
        ),
      ),
    );
  }
}

class _CraftTab extends StatelessWidget {
  const _CraftTab({
    required this.index,
    required this.onTemplates,
    required this.onGuestSignIn,
  });
  final VoidCallback onTemplates;
  final VoidCallback? onGuestSignIn;
  final int index;
  static const _titles = ['Home', 'My CVs', 'Templates'];

  void _showAccount(BuildContext context) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (popup) => CupertinoActionSheet(
        title: const Text('Account'),
        message: Text(
          onGuestSignIn == null
              ? 'You’re using the offline preview. Account and cloud saving aren’t connected.'
              : 'You’re using CraftMyCV as a guest. Your draft stays on this device and won’t sync to an account.',
        ),
        actions: [
          if (onGuestSignIn case final signIn?)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(popup).pop();
                signIn();
              },
              child: const Text('Back to sign in'),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(popup).pop(),
          child: const Text('Done'),
        ),
      ),
    );
  }

  void _example(BuildContext context, {String template = 'default'}) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => CraftPdfScreen(
          cv: craftSampleCv.copyWith(templateId: template),
          sample: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: [
          CupertinoSliverNavigationBar(
            brightness: Theme.of(context).brightness,
            largeTitle: index == 0
                ? const CraftWordmark(titleSize: 23)
                : Text(_titles[index]),
            middle: index == 0 ? const CraftWordmark() : null,
            alwaysShowMiddle: index != 0,
            trailing: index == 0
                ? CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => _showAccount(context),
                    child: const Icon(
                      CupertinoIcons.person_crop_circle,
                      semanticLabel: 'Account',
                    ),
                  )
                : null,
          ),
          SliverSafeArea(
            top: false,
            sliver: SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: switch (index) {
                        0 => [
                          CraftHomeWorkspace(
                            onDraft: () => CvFormScreen.openLocal(context),
                            onExample: () => _example(context),
                            onTemplates: onTemplates,
                          ),
                        ],
                        1 => [const CraftMyCvsWorkspace()],
                        _ => [
                          CraftTemplateGallery(
                            onOpen: (id) => _example(context, template: id),
                          ),
                        ],
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
