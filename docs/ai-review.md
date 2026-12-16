# Enhance CV: local verification and rollout checklist

The normal app does not show AI actions unless a build explicitly enables AI and provides the appropriate HTTPS endpoint. The offline preview never uses remote AI. The functions are also disabled unless their environment explicitly enables them.

- Polish uses the experience, education, and skills of an existing CV, or text supplied by the user. No PDF or Word uploads are advertised.
- The app excludes structured contact fields, masks recognizable email addresses and phone numbers, and shows the exact outgoing text. The user must remove private details that remain in free text and approve sending.
- Suggestions begin unchecked. The app only applies explicitly selected edits with a unique source match and unchanged numeric tokens. This does not validate every possible factual claim. Review the wording before copying; the original CV is not overwritten.
- The backend's Firebase Admin token check and shared five-request daily allowance run before any OpenAI request. The server-only Firestore quota collection must stay inaccessible to client applications. Functions do not log CV text or raw provider responses.
- Verify the target is a separate staging Firebase project before setting `CRAFTMYCV_ENABLE_LIVE_AI=true` there. Configure the server secret privately. After staging deployment, provide its confirmed function URLs through `CRAFTMYCV_POLISH_URL` and, only if testing cover letters, `CRAFTMYCV_COVER_LETTER_URL`; enable the staging app with `CRAFTMYCV_ENABLE_AI=true`.
- In staging, use fictional CVs. Verify real token validation, concurrent quota enforcement, failure messages, and an end-to-end review. Do not deploy or enable the live functions until the owner approves. Existing deployed versions are not modified by this local branch.

Local checks: `flutter test test/craft_ai_review_test.dart`; from `functions/`, `npm ci && npm run build && node --test test/ai_access.test.cjs`.
