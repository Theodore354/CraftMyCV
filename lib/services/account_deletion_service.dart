import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

import '../cv_storage.dart';
import 'craft_draft_store.dart';

enum AccountDeletionResult { complete, localCleanupIncomplete }

class AccountDeletionService {
  static const enabled = bool.fromEnvironment(
    'CRAFTMYCV_ENABLE_ACCOUNT_DELETION',
  );

  Future<AccountDeletionResult> delete(User user, String password) async {
    final auth = FirebaseAuth.instance;
    final email = user.email;
    if (email == null || auth.currentUser?.uid != user.uid) {
      throw StateError('No matching account');
    }
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: password),
    );
    final token = await user.getIdToken(true);
    if (token == null || auth.currentUser?.uid != user.uid) {
      throw StateError('Unable to verify account');
    }
    final project = Firebase.app().options.projectId;
    final endpoint = Uri.https(
      'us-central1-$project.cloudfunctions.net',
      '/deleteAccount',
    );
    final response = await http
        .post(endpoint, headers: {'Authorization': 'Bearer $token'})
        .timeout(const Duration(seconds: 310));
    if (response.statusCode != 200) throw StateError('Deletion not confirmed');
    var result = AccountDeletionResult.complete;
    try {
      await clearLocalAccount(
        user.uid,
        CraftDraftStore.clear,
        (uid) => CvStorage.clear(uid: uid),
      );
    } catch (_) {
      result = AccountDeletionResult.localCleanupIncomplete;
    } finally {
      // Never sign out a different account that may have started in the meantime.
      if (auth.currentUser?.uid == user.uid) await auth.signOut();
    }
    return result;
  }

  static Future<void> clearLocalAccount(
    String uid,
    Future<void> Function(String) clearDraft,
    Future<void> Function(String) clearCache,
  ) => Future.wait([clearDraft(uid), clearCache(uid)]);
}
