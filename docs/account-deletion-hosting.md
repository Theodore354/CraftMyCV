# Outside-app account deletion on Firebase Hosting

The standalone page at `/account-deletion/` is an alternative to the in-app
request path. It verifies ownership through a fresh Firebase email/password sign-in
in browser memory. Its own request sends only the Firebase ID token to
`/api/account-deletion`, which rewrites to the existing `deleteAccount` function
in the same Firebase project. The function rechecks the recent sign-in and uses
only the UID from the verified token. No app installation is needed.

Use a dedicated Hosting site in a **separate Firebase staging project** first.
Create or select its web app, enable Email/Password sign-in, then map the Hosting
target `account-deletion` to that staging site (an explicit target alias; do not
put a real production alias or credentials in this checkout). Browser Firebase
public configuration comes from [Hosting's reserved init JSON](https://firebase.google.com/docs/hosting/reserved-urls).
If the staging project requires reCAPTCHA for password sign-in, this deployment
must explicitly support it with reviewed SDK and CSP settings before release.

Follow the rules and function staging sequence in
[the release checklist](account-deletion-release-checklist.md). Then verify the
public page on the dedicated staging Hosting site, including tests on a signed-out
browser and mobile browser:

- No deletion before the person checks the box and submits.
- A wrong password cannot send a deletion request; password is never in a URL,
  local storage, Hosting request or deletion-function body.
- The Hosting rewrite passes the bearer token and preserves the function
  status; only HTTP 200 displays success. Missing or stale tokens fail closed.
- A fresh fictional test account with a CV is removed; another test account and
  client-only drafts/PDFs are unaffected. A lost connection or partial failure
  does not display success.
- Verify the live page's approved retention/backup disclosures before publishing,
  then list the public deletion URL in Play Console and the privacy policy.
  Provide a verified support channel for people who cannot sign in.

This patch adds configuration and source only. It does not create a web app,
bind a Hosting target, turn on the endpoint, or deploy anything. No test or
production Firebase accounts were accessed by its local syntax checks.
