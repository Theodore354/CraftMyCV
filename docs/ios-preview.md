# Craft My CV: iOS preview checkpoint

This is a local debug preview, not a release or a Firebase deployment. The normal signed-in app still starts from `lib/main.dart`. Offline preview starts with:

    flutter pub get
    flutter run -d <simulator-id> -t lib/main_ios_preview.dart --dart-define=CRAFTMYCV_OFFLINE_PREVIEW=true

Use a matching Flutter/Xcode setup and CocoaPods on macOS. If you run the signed-in app, use the project’s own existing Firebase configuration. Do not add credentials to source control. The simulator-only dependency overrides and local package copies are intentionally excluded from this patch.

## Included

- iPhone-first Home, My CVs and Templates, with system Light and Dark Mode.
- Four-step CV editor, first-CV tips, local Save and Resume, and work/education sheets.
- Real template thumbnails, sample CV, and PDF preview/export.
- Baseline PDF font, form, Android manifest, and Firestore rules updates. Rules are included as source only; they are not deployed by this checkpoint.

## Checks

    flutter test
    flutter test --dart-define=CRAFTMYCV_OFFLINE_PREVIEW=true test/craft_draft_test.dart test/craft_editor_test.dart test/craft_entry_sheet_test.dart test/craft_ios_shell_test.dart test/craft_layout_test.dart test/craft_my_cvs_workspace_test.dart test/craft_template_picker_test.dart test/pdf_service_test.dart
