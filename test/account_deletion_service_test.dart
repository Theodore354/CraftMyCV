import 'package:cv_helper_app/cv_storage.dart';
import 'package:cv_helper_app/services/account_deletion_service.dart';
import 'package:cv_helper_app/services/craft_draft_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('local cleanup targets only the signed-in account', () async {
    SharedPreferences.setMockInitialValues({
      'craft_my_cv_local_draft_v1:account-a': '{}',
      'craft_my_cv_local_draft_v1:account-b': '{}',
      'craft_my_cv_local_draft_v1': '{}',
    });
    await CvStorage.add('A', uid: 'account-a');
    await CvStorage.add('B', uid: 'account-b');
    await CvStorage.add('guest');
    await AccountDeletionService.clearLocalAccount(
      'account-a',
      CraftDraftStore.clear,
      (uid) => CvStorage.clear(uid: uid),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('craft_my_cv_local_draft_v1:account-a'), isFalse);
    expect(prefs.containsKey('craft_my_cv_local_draft_v1:account-b'), isTrue);
    expect(prefs.containsKey('craft_my_cv_local_draft_v1'), isTrue);
    await CvStorage.load(uid: 'account-a');
    expect(CvStorage.savedCvs.value, isEmpty);
    await CvStorage.load(uid: 'account-b');
    expect(CvStorage.savedCvs.value, ['B']);
    await CvStorage.load();
    expect(CvStorage.savedCvs.value, ['guest']);
  });
}
