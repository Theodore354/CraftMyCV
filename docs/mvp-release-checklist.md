# CraftMyCV MVP: build, resume, export

**Scope:** A first-time job seeker can make a truthful CV on their phone without
an account or a network connection. Keep AI off. Cloud account features are not
required for this core flow; any public release that offers account creation
needs its separate account-deletion checks completed first.

## What to verify on each target device

1. Start as a new guest while offline; open the example, then start a new CV.
2. Enter fictional contact details and use the Experience guide for a project,
   volunteer role, or side gig. Review and edit the bullet before adding it.
3. Close and reopen the app. Check that the name, accepted bullet, and current
   step are restored. Don't clear any existing data to run this check.
4. Open the optional CV review, fix a suggestion, and confirm it disappears.
   Also verify an outstanding suggestion does not prevent viewing the PDF.
5. Switch templates, save a PDF to the device, open that file outside the app,
   and confirm contents, page count, and chosen layout. Cancel a save and
   confirm the app does not show a success message.
6. Turn on Reduce Motion and test the guide and review again at larger text.
   State changes should remain clear with no unnecessary transitions.

## Before public release

- [ ] Walk through the latest build on iPhone and a real Android phone.
- [ ] Get a few first-time applicants to complete a fictional CV unassisted;
  fix any issue that prevents them getting a PDF.
- [ ] Decide which account features will ship. If accounts are offered, verify
  the hosted account-deletion flow and external request page separately.
- [ ] Prepare signed release builds and check the store and privacy setup.
- [ ] Keep AI and any unverified cloud features disabled. Release requires
  explicit approval; a GitHub push is not a deployment.

Local emulator results and simulator builds do not establish real-device or
production readiness. Do not use any real CVs for smoke tests.
