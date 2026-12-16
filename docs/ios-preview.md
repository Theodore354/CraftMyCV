# CraftMyCV on iOS

## Signed-in app

Run `flutter run -t lib/main.dart` after installing Flutter, Xcode and CocoaPods and running `flutter pub get`. The main app uses the redesigned workspace on both mobile platforms. Android keeps its existing Firebase options.

For iOS, place the Firebase Apple app configuration for project `cv-helper-app` and bundle ID `com.example.cvHelperApp` at `ios/Runner/GoogleService-Info.plist`. The Xcode build copies it into the app bundle when present. Keep it out of version control.

Home resumes one local draft per account. In the editor, preview the CV, choose a template and tap **Save to My CVs** to write to Firestore. **Save PDF** exports a file separately. Go to **My CVs → Saved CVs** to open, edit, duplicate or delete cloud documents. The Home account icon opens Profile.

## Offline preview

The debug preview uses separate local storage and skips Firebase. Run the following commands.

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
