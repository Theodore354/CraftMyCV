import { onRequest } from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import { getAuth } from "firebase-admin/auth";
import { getFirestore, Timestamp } from "firebase-admin/firestore";
import { deleteOwnAccount } from "./account_deletion";

/** Deploy rules first. Enable only in a project that has passed the deletion checklist. */
export const deleteAccount = onRequest({ region: "us-central1", cors: false, timeoutSeconds: 300 }, async (req, res) => {
  res.set("Cache-Control", "no-store");
  if (req.method !== "POST") {
    res.set("Allow", "POST").status(405).send();
    return;
  }
  if (process.env.CRAFTMYCV_ENABLE_ACCOUNT_DELETION !== "true") {
    res.status(503).send();
    return;
  }
  const db = getFirestore();
  const status = await deleteOwnAccount(
    req.get("authorization"),
    async (token) => {
      const user = await getAuth().verifyIdToken(token, true);
      return { uid: user.uid, provider: user.firebase.sign_in_provider, authTime: user.auth_time };
    },
    (uid) => db.collection("privateAccountDeletion").doc(uid).set({
      // Old ID tokens can be accepted by Firestore until expiry. Keep writes
      // blocked through that window even after the Auth user is gone.
      expireAt: Timestamp.fromMillis(Date.now() + 24 * 60 * 60 * 1000),
    }),
    async (uid) => {
      await db.recursiveDelete(db.collection("users").doc(uid));
      await db.collection("privateAiQuota").doc(uid).delete();
    },
    async (uid) => {
      try {
        await getAuth().deleteUser(uid);
      } catch (error) {
        if ((error as { code?: string }).code !== "auth/user-not-found") throw error;
      }
    },
  );
  if (status === 503) logger.warn("Account deletion did not complete");
  res.status(status).send();
});
