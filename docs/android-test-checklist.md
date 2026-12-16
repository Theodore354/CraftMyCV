# CraftMyCV: Android device smoke test

Use only a debug APK from the current work. This is not a Play Store release.
Use fictional details and keep the AI and deletion feature flags off in the
ordinary tester build.

1. Open the app and select **Continue without an account**. Check that Home
   shows **Start a CV** and **See an example** when no local draft exists.
2. Start a CV as Ama Test (ama.test@example.com). Open and close the keyboard,
   then check spacing, visible focus, and whether Continue remains reachable.
3. Go to Experience, add an example role or volunteer task, and confirm its
   dates and details. Close and reopen the app.
4. Select **Resume draft**. Confirm both the step and entered information
   survived. Review the Classic or Modern PDF preview.
5. Save the PDF, open the actual saved file, and verify the displayed
   name, dates, text and layout. Cancel a second export and verify it does
   not show a success message.
6. Ask the tester to describe what they expected each main button to do.
   Note font scaling, keyboard issues, navigation and any places where the
   first action is unclear.

Record the Android model, Android version, build commit (plus any local
changes), and each pass/fail. Separately verify signed-in flows with a
staging account. Account deletion and AI require their own staging
checklists; these steps do not approve publishing.
