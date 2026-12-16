import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/index.dart';

class CraftDraft {
  const CraftDraft({
    required this.cv,
    required this.step,
    this.pendingSkill = '',
  });

  final CvModel cv;
  final int step;
  final String pendingSkill;

  bool get hasContent =>
      [
        cv.fullName,
        cv.email,
        cv.phone,
        cv.location,
        pendingSkill,
      ].any((value) => value.trim().isNotEmpty) ||
      cv.workExperience.isNotEmpty ||
      cv.education.isNotEmpty ||
      cv.skills.isNotEmpty;
}

class CraftDraftStore {
  static String _key(String? uid) => uid == null
      ? 'craft_my_cv_local_draft_v1'
      : 'craft_my_cv_local_draft_v1:$uid';
  static final revision = ValueNotifier<int>(0);
  static Future<void>? _pending;

  static Future<void> clear(String uid) async {
    await _pending;
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(_key(uid))) {
      throw StateError('Could not clear draft');
    }
    revision.value++;
  }

  static Future<CraftDraft?> read({String? uid}) async {
    await _pending;
    final raw = (await SharedPreferences.getInstance()).getString(_key(uid));
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final step = map['step'] as int;
      if (step < 0 || step > 3) return null;
      final draft = CraftDraft(
        cv: CvModel.fromMap(map['cv'] as Map<String, dynamic>),
        step: step,
        pendingSkill: map['pendingSkill'] as String? ?? '',
      );
      return draft.hasContent ? draft : null;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  static Future<bool> write(CraftDraft draft, {String? uid}) {
    final raw = jsonEncode({
      'step': draft.step,
      'cv': draft.cv.toMap(),
      'pendingSkill': draft.pendingSkill,
    });
    final write = (_pending ?? Future<void>.value()).then((_) async {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(_key(uid)) == raw) return false;
      if (!draft.hasContent && !prefs.containsKey(_key(uid))) return false;
      final saved = draft.hasContent
          ? await prefs.setString(_key(uid), raw)
          : await prefs.remove(_key(uid));
      if (!saved) throw StateError('Could not write the local CV draft');
      revision.value++;
      return draft.hasContent;
    });
    final settled = write.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    _pending = settled;
    settled.then((_) {
      if (identical(_pending, settled)) _pending = null;
    });
    return write;
  }
}
