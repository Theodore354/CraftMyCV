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
  static const _key = 'craft_my_cv_local_draft_v1';
  static final revision = ValueNotifier<int>(0);
  static Future<void>? _pending;

  static Future<CraftDraft?> read() async {
    await _pending;
    final raw = (await SharedPreferences.getInstance()).getString(_key);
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

  static Future<bool> write(CraftDraft draft) {
    final raw = jsonEncode({
      'step': draft.step,
      'cv': draft.cv.toMap(),
      'pendingSkill': draft.pendingSkill,
    });
    final write = (_pending ?? Future<void>.value()).then((_) async {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(_key) == raw) return false;
      if (!draft.hasContent && !prefs.containsKey(_key)) return false;
      final saved = draft.hasContent
          ? await prefs.setString(_key, raw)
          : await prefs.remove(_key);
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
