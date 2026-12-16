# Account deletion: release requirements

**Not deployed.** The app and the backend are independently disabled by default.
Test them in a separate Firebase project with fictional accounts and CVs before
enabling them on production. Do not send test passwords, access tokens or CV data
to logs. Never point the local test suite at a production project.

1. In the test project, publish the reviewed Firestore rules **before** enabling
   the function. The rules block access to the deleting user's cloud CV documents
   after cleanup starts. Ensure the function's service account can delete only
   what is needed and is authorized to delete Firebase Auth users.
2. Configure Firestore TTL on field **expireAt** in collection
   **privateAccountDeletion**. The marker contains the Firebase UID (as its
   document ID) and expiration time only. Keep it at least through the old ID
   token lifetime so a second logged-in client cannot recreate CVs after Auth is
   deleted. A longer TTL deletion delay is safe. Never client-expose the marker.
3. In that test environment, enable the function with
   `CRAFTMYCV_ENABLE_ACCOUNT_DELETION=true` and build the signed-in test app
   with `--dart-define=CRAFTMYCV_ENABLE_ACCOUNT_DELETION=true`. For iOS and
   Android, verify cancellation, wrong password, stale session, retry after
   transient failure, deletion of Auth, Firestore CVs and quota records, and
   inability to sign in or write afterward. Set up a separate account and guest
   draft to confirm neither is deleted. Verify exported PDFs in the device's
   Files or Downloads stay unaffected. If the network drops after submission,
   check backend state before reporting success. The server deletes Auth last.
4. Before general release, verify Firebase client persistence on installed
   Android/iOS versions. The app clears its own UID-scoped draft and cached
   CVs; it does not wipe Firestore's SDK-managed, device-wide cache, other
   accounts' data, PDFs outside the app, or offline data on other devices.
   Do not represent account deletion as deleting those copies.
5. External request path (required before launch if accounts are offered):
   publish a public HTTPS page titled **Delete your Craft My CV account** that
   works without installing the app. Name Craft My CV, specify what is
   deleted (account, cloud CVs and quota data) and the applicable retention
   period for backups/logs, explain that PDFs saved elsewhere are not affected,
   and give users a way to submit the request and verify account ownership.
   Recommended: use Firebase's hosted email-link or a staffed support form
   followed by an ownership challenge; **do not ask anyone to submit their
   password or CV**. Have an authorized operator process verified requests
   through the same ordered cleanup; log the outcome privately without CV
   content. Test verification and completion from outside the app. Add the real
   public URL in Play Console and the privacy policy. No verified support inbox,
   hosted public URL, or external request intake is configured by this patch.
