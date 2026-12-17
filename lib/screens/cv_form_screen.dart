import 'dart:async';

import 'package:cv_helper_app/screens/cv_ready_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageRoute;
import '../widgets/craft_brand.dart';
import '../widgets/craft_cv_review_sheet.dart';
import '../utils/craft_cv_review.dart';
import '../widgets/craft_entry_sheet.dart';
import '../widgets/craft_experience_guide.dart';
import '../widgets/craft_editor_panel.dart';
import 'craft_pdf_screen.dart';
import '../services/craft_draft_store.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cv_helper_app/models/index.dart';
import 'package:cv_helper_app/services/firestore_service.dart';
import 'package:cv_helper_app/screens/cv_preview_screen.dart';
import 'package:cv_helper_app/utils/date_validator.dart';

class CvFormScreen extends StatefulWidget {
  final CvModel? initial;

  final CraftDraft? localDraft;
  final String? uid;
  final bool persistDraft;
  const CvFormScreen({
    super.key,
    this.initial,
    this.uid,
    this.localDraft,
    this.persistDraft = false,
  });

  static Future<void> openLocal(
    BuildContext context, {
    String? uid,
    bool replace = false,
  }) async {
    CraftDraft? draft;
    try {
      draft = await CraftDraftStore.read(uid: uid);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the saved draft. Please try again.'),
        ),
      );
      return;
    }
    if (!context.mounted) return;
    final route = CupertinoPageRoute<bool>(
      builder: (_) =>
          CvFormScreen(uid: uid, localDraft: draft, persistDraft: true),
    );
    if (replace) {
      await Navigator.of(context).pushReplacement(route);
    } else {
      await Navigator.of(context).push(route);
    }
  }

  @override
  State<CvFormScreen> createState() => _CvFormScreenState();
}

class _CvFormScreenState extends State<CvFormScreen>
    with WidgetsBindingObserver {
  Timer? _draftTimer;
  Timer? _savedPillTimer;
  bool _showSavedPill = false;
  bool _draftChanged = false;
  bool _shownSaveError = false;
  final _formKey = GlobalKey<FormState>();

  String fullName = '';
  String email = '';
  String phone = '';
  String location = '';
  List<WorkEntry> workExperience = [];
  List<EducationEntry> education = [];
  List<String> skills = [];

  final skillController = TextEditingController();
  bool _savingCv = false;

  @override
  void initState() {
    super.initState();
    final init = widget.localDraft?.cv ?? widget.initial;
    _craftStep = widget.localDraft?.step ?? 0;
    skillController.text = widget.localDraft?.pendingSkill ?? '';
    if (widget.persistDraft) {
      WidgetsBinding.instance.addObserver(this);
      skillController.addListener(_queueCraftDraft);
    }
    if (init != null) {
      fullName = init.fullName;
      email = init.email;
      phone = init.phone;
      location = init.location;
      workExperience = List<WorkEntry>.from(init.workExperience);
      education = List<EducationEntry>.from(init.education);
      skills = List<String>.from(init.skills);
    }
  }

  @override
  void dispose() {
    if (widget.persistDraft) {
      WidgetsBinding.instance.removeObserver(this);
      skillController.removeListener(_queueCraftDraft);
      _flushCraftDraft();
    }
    _savedPillTimer?.cancel();
    skillController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _flushCraftDraft();
  }

  void _queueCraftDraft() {
    if (!widget.persistDraft) return;
    _draftChanged = true;
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 240), _flushCraftDraft);
  }

  void _flushCraftDraft() {
    _draftTimer?.cancel();
    if (!widget.persistDraft || !_draftChanged) return;
    _draftChanged = false;
    unawaited(
      CraftDraftStore.write(
            CraftDraft(
              cv: _craftSnapshot(includePendingSkill: false),
              step: _craftStep,
              pendingSkill: skillController.text,
            ),
            uid: widget.uid,
          )
          .then<void>((saved) {
            if (!mounted || !saved) return;
            _shownSaveError = false;
            _savedPillTimer?.cancel();
            setState(() => _showSavedPill = true);
            _savedPillTimer = Timer(const Duration(milliseconds: 1550), () {
              if (mounted) setState(() => _showSavedPill = false);
            });
          })
          .catchError((Object _) {
            if (!mounted) return;
            _draftChanged = true;
            if (_shownSaveError) return;
            _shownSaveError = true;
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              const SnackBar(
                content: Text('This draft could not be saved on this device.'),
              ),
            );
          }),
    );
  }

  // ======= SAVE / PREVIEW =======
  Future<void> _previewAndSave() async {
    if (_savingCv || !_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    final cv = CvModel(
      id: widget.initial?.id ?? '',
      fullName: fullName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      location: location.trim(),
      workExperience: workExperience,
      education: education,
      skills: skills,
      templateId: widget.initial?.templateId ?? 'default',
    );

    final confirmed = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(builder: (_) => CvPreviewScreen(cv: cv)),
    );

    if (!mounted || (confirmed != true && confirmed is! Map)) return;

    final templateId = confirmed is Map
        ? confirmed['templateId']?.toString() ?? cv.templateId
        : cv.templateId;
    final templateTitle = confirmed is Map
        ? confirmed['title']?.toString() ?? 'Selected template'
        : templateId == 'default'
        ? 'Default Template'
        : 'Saved template';
    if (const bool.fromEnvironment('CRAFTMYCV_OFFLINE_PREVIEW')) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CvReadyScreen(
            cv: cv.copyWith(templateId: templateId),
            templateId: templateId,
            templateTitle: templateTitle,
          ),
        ),
      );
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in again before saving.')),
      );
      return;
    }

    setState(() => _savingCv = true);
    try {
      final toSave = cv.copyWith(templateId: templateId);
      final id = await FirestoreService.upsertCv(user.uid, toSave);
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) {
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CvReadyScreen(
            cv: toSave.copyWith(id: id),
            templateId: templateId,
            templateTitle: templateTitle,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your CV. Your edits are still here.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _savingCv = false);
    }
  }

  Future<void> _openExperienceGuide() async {
    final bullet = await showCraftExperienceGuide(context);
    if (!mounted || bullet == null) return;
    final entry = await showCraftEntrySheet(
      context,
      education: false,
      initial: CraftEntryFields(details: bullet),
      creating: true,
    );
    if (!mounted || entry == null) return;
    final result = WorkEntry(
      jobTitle: entry.title,
      company: entry.organization,
      start: entry.start,
      end: entry.end,
      responsibilities: entry.details.isEmpty ? null : entry.details,
    );
    _changeCraftEntry(() {
      workExperience.add(result);
      _newCraftEntry = result;
    });
  }

  // ======= DIALOGS =======
  Future<WorkEntry?> _showWorkEntryDialog({WorkEntry? initial}) async {
    if (const bool.fromEnvironment('CRAFTMYCV_OFFLINE_PREVIEW')) {
      final entry = await showCraftEntrySheet(
        context,
        education: false,
        initial: initial == null
            ? null
            : CraftEntryFields(
                title: initial.jobTitle,
                organization: initial.company,
                start: initial.start,
                end: initial.end,
                details: initial.responsibilities ?? '',
              ),
      );
      return entry == null
          ? null
          : WorkEntry(
              jobTitle: entry.title,
              company: entry.organization,
              start: entry.start,
              end: entry.end,
              responsibilities: entry.details.isEmpty ? null : entry.details,
            );
    }
    final form = GlobalKey<FormState>();
    final jobCtl = TextEditingController(text: initial?.jobTitle ?? '');
    final companyCtl = TextEditingController(text: initial?.company ?? '');
    final startCtl = TextEditingController(text: initial?.start ?? '');
    final endCtl = TextEditingController(text: initial?.end ?? '');
    final respCtl = TextEditingController(
      text: initial?.responsibilities ?? '',
    );

    return showDialog<WorkEntry>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          initial == null ? 'Add Work Experience' : 'Edit Work Experience',
        ),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextFormField(
                  controller: jobCtl,
                  decoration: const InputDecoration(labelText: 'Job Title *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                TextFormField(
                  controller: companyCtl,
                  decoration: const InputDecoration(labelText: 'Company *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                TextFormField(
                  controller: startCtl,
                  decoration: const InputDecoration(
                    labelText: 'Start (e.g., Jan 2020) *',
                  ),
                  validator: (v) => DateValidator.validateDate(v),
                ),
                TextFormField(
                  controller: endCtl,
                  decoration: const InputDecoration(
                    labelText: 'End (e.g., Dec 2022 or Present) *',
                  ),
                  validator: (v) =>
                      DateValidator.validateDateRange(startCtl.text, v),
                ),
                TextFormField(
                  controller: respCtl,
                  decoration: const InputDecoration(
                    labelText: 'Responsibilities (optional)',
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState?.validate() != true) return;
              Navigator.pop(
                ctx,
                WorkEntry(
                  jobTitle: jobCtl.text.trim(),
                  company: companyCtl.text.trim(),
                  start: startCtl.text.trim(),
                  end: endCtl.text.trim(),
                  responsibilities: respCtl.text.trim().isEmpty
                      ? null
                      : respCtl.text.trim(),
                ),
              );
            },
            child: Text(initial == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );
  }

  Future<EducationEntry?> _showEducationDialog({
    EducationEntry? initial,
  }) async {
    if (const bool.fromEnvironment('CRAFTMYCV_OFFLINE_PREVIEW')) {
      final entry = await showCraftEntrySheet(
        context,
        education: true,
        initial: initial == null
            ? null
            : CraftEntryFields(
                title: initial.degree,
                organization: initial.institution,
                start: initial.start,
                end: initial.end,
                details: initial.description ?? '',
              ),
      );
      return entry == null
          ? null
          : EducationEntry(
              degree: entry.title,
              institution: entry.organization,
              start: entry.start,
              end: entry.end,
              description: entry.details.isEmpty ? null : entry.details,
            );
    }
    final form = GlobalKey<FormState>();
    final degreeCtl = TextEditingController(text: initial?.degree ?? '');
    final instCtl = TextEditingController(text: initial?.institution ?? '');
    final startCtl = TextEditingController(text: initial?.start ?? '');
    final endCtl = TextEditingController(text: initial?.end ?? '');
    final descCtl = TextEditingController(text: initial?.description ?? '');

    return showDialog<EducationEntry>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(initial == null ? 'Add Education' : 'Edit Education'),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextFormField(
                  controller: degreeCtl,
                  decoration: const InputDecoration(labelText: 'Degree *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                TextFormField(
                  controller: instCtl,
                  decoration: const InputDecoration(labelText: 'Institution *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                TextFormField(
                  controller: startCtl,
                  decoration: const InputDecoration(
                    labelText: 'Start (e.g., Jan 2018) *',
                  ),
                  validator: (v) => DateValidator.validateDate(v),
                ),
                TextFormField(
                  controller: endCtl,
                  decoration: const InputDecoration(
                    labelText: 'End (e.g., Dec 2022 or Present) *',
                  ),
                  validator: (v) =>
                      DateValidator.validateDateRange(startCtl.text, v),
                ),
                TextFormField(
                  controller: descCtl,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState?.validate() != true) return;
              Navigator.pop(
                ctx,
                EducationEntry(
                  degree: degreeCtl.text.trim(),
                  institution: instCtl.text.trim(),
                  start: startCtl.text.trim(),
                  end: endCtl.text.trim(),
                  description: descCtl.text.trim().isEmpty
                      ? null
                      : descCtl.text.trim(),
                ),
              );
            },
            child: Text(initial == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );
  }

  // ======= UI HELPERS =======
  InputDecoration _prettyInputDecoration(
    BuildContext context, {
    required String hint,
    required IconData icon,
  }) {
    final primary = Theme.of(context).colorScheme.primary;
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      prefixIconConstraints: const BoxConstraints(minWidth: 56),
      prefixIcon: Padding(
        padding: const EdgeInsets.only(left: 12, right: 8),
        child: _IconBubble(icon: icon, color: primary),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: BorderSide(color: primary, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(28),
        borderSide: const BorderSide(color: Colors.red),
      ),
    );
  }

  Widget _fieldLabel(BuildContext context, String text) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 4),
      child: Text(
        text,
        style: TextStyle(color: primary, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text, VoidCallback onAdd) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Row(
        children: [
          Text(
            text,
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const Spacer(),
          OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Add'),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  void _changeCraftEntry(VoidCallback update) {
    if (!mounted) return;
    setState(update);
    _queueCraftDraft();
  }

  Widget _workCard(int i, WorkEntry w) {
    return Dismissible(
      key: ValueKey('work_${i}_${w.jobTitle}_${w.company}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async => await _confirmDelete('work experience'),
      onDismissed: (_) => _changeCraftEntry(() => workExperience.removeAt(i)),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        color: Colors.red.withValues(alpha: 0.12),
        child: const Icon(Icons.delete_outline),
      ),
      child: Card(
        elevation: 0.5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.work_outline)),
          title: Text('${w.jobTitle} — ${w.company}'),
          subtitle: Text(
            [
              '${w.start} — ${w.end}',
              if ((w.responsibilities ?? '').isNotEmpty) w.responsibilities!,
            ].join('\n'),
          ),
          onTap: () async {
            final edited = await _showWorkEntryDialog(initial: w);
            if (edited != null) {
              _changeCraftEntry(() => workExperience[i] = edited);
            }
          },
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final edited = await _showWorkEntryDialog(initial: w);
                  if (edited != null) {
                    _changeCraftEntry(() => workExperience[i] = edited);
                  }
                },
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await _confirmDelete('work experience')) {
                    _changeCraftEntry(() => workExperience.removeAt(i));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _eduCard(int i, EducationEntry e) {
    return Dismissible(
      key: ValueKey('edu_${i}_${e.degree}_${e.institution}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async => await _confirmDelete('education'),
      onDismissed: (_) => _changeCraftEntry(() => education.removeAt(i)),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        color: Colors.red.withValues(alpha: 0.12),
        child: const Icon(Icons.delete_outline),
      ),
      child: Card(
        elevation: 0.5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.school_outlined)),
          title: Text('${e.degree} — ${e.institution}'),
          subtitle: Text(
            [
              '${e.start} — ${e.end}',
              if ((e.description ?? '').isNotEmpty) e.description!,
            ].join('\n'),
          ),
          onTap: () async {
            final edited = await _showEducationDialog(initial: e);
            if (edited != null) _changeCraftEntry(() => education[i] = edited);
          },
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final edited = await _showEducationDialog(initial: e);
                  if (edited != null) {
                    _changeCraftEntry(() => education[i] = edited);
                  }
                },
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  if (await _confirmDelete('education')) {
                    _changeCraftEntry(() => education.removeAt(i));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(String what) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete item?'),
        content: Text('Are you sure you want to remove this $what?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  int _craftStep = 0;
  int _craftStepDirection = 0;
  Object? _newCraftEntry;
  final _craftMotion = const Duration(milliseconds: 160);
  final _contactKey = GlobalKey<FormState>();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();

  void _advanceCraftEditor() {
    if (_craftStep == 0 && !(_contactKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();
    if (_craftStep < 3) {
      setState(() {
        _craftStepDirection = 1;
        _newCraftEntry = null;
        _craftStep++;
      });
      _queueCraftDraft();
      _flushCraftDraft();
      return;
    }
    _addCraftSkill(skillController.text);
    _openCraftReview();
  }

  CvModel _craftSnapshot({bool includePendingSkill = true}) {
    final pendingSkill = skillController.text.trim();
    return CvModel(
      id: widget.initial?.id ?? '',
      fullName: fullName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      location: location.trim(),
      workExperience: List.of(workExperience),
      education: List.of(education),
      skills: [
        ...skills,
        if (includePendingSkill &&
            pendingSkill.isNotEmpty &&
            !skills.any(
              (skill) => skill.toLowerCase() == pendingSkill.toLowerCase(),
            ))
          pendingSkill,
      ],
      templateId: widget.initial?.templateId ?? 'default',
    );
  }

  Future<void> _openCraftReview() async {
    FocusScope.of(context).unfocus();
    final choice = await showCraftCvReview(
      context,
      reviewCraftCv(_craftSnapshot()),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case CraftReviewPreview():
        await _openCraftPreview();
      case CraftReviewFix(:final issue):
        await _fixReviewIssue(issue);
    }
  }

  Future<void> _fixReviewIssue(CraftReviewIssue issue) async {
    final step = switch (issue.target) {
      CraftReviewTarget.name || CraftReviewTarget.email => 0,
      CraftReviewTarget.experienceDetails ||
      CraftReviewTarget.experienceDates => 1,
      CraftReviewTarget.educationDates => 2,
    };
    setState(() {
      _craftStepDirection = step < _craftStep ? -1 : 1;
      _craftStep = step;
      _newCraftEntry = null;
    });
    _queueCraftDraft();
    _flushCraftDraft();
    if (step == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _craftStep != 0) return;
        (issue.target == CraftReviewTarget.name ? _nameFocus : _emailFocus)
            .requestFocus();
      });
      return;
    }
    final index = issue.index!;
    if (step == 1) {
      final work = workExperience[index];
      final edited = await showCraftEntrySheet(
        context,
        education: false,
        focus: issue.target == CraftReviewTarget.experienceDates
            ? CraftEntryFocus.dates
            : CraftEntryFocus.details,
        initial: CraftEntryFields(
          title: work.jobTitle,
          organization: work.company,
          start: work.start,
          end: work.end,
          details: work.responsibilities ?? '',
        ),
      );
      if (!mounted || edited == null) return;
      _changeCraftEntry(
        () => workExperience[index] = WorkEntry(
          jobTitle: edited.title,
          company: edited.organization,
          start: edited.start,
          end: edited.end,
          responsibilities: edited.details.isEmpty ? null : edited.details,
        ),
      );
    } else {
      final school = education[index];
      final edited = await showCraftEntrySheet(
        context,
        education: true,
        focus: CraftEntryFocus.dates,
        initial: CraftEntryFields(
          title: school.degree,
          organization: school.institution,
          start: school.start,
          end: school.end,
          details: school.description ?? '',
        ),
      );
      if (!mounted || edited == null) return;
      _changeCraftEntry(
        () => education[index] = EducationEntry(
          degree: edited.title,
          institution: edited.organization,
          start: edited.start,
          end: edited.end,
          description: edited.details.isEmpty ? null : edited.details,
        ),
      );
    }
  }

  Future<void> _openCraftPreview() async {
    FocusScope.of(context).unfocus();
    _flushCraftDraft();
    final cv = _craftSnapshot();
    final saved = await Navigator.of(context).push<bool>(
      CupertinoPageRoute<bool>(
        builder: (_) => CraftPdfScreen(
          cv: cv,
          uid: widget.uid,
          allowCloudSave: widget.uid != null,
        ),
      ),
    );
    if (saved != true || !mounted) return;
    final uid = widget.uid;
    if (widget.persistDraft && uid != null) {
      try {
        await CraftDraftStore.clear(uid);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('CV saved. Could not clear the local draft.'),
            ),
          );
        }
      }
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  void _addCraftSkill(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return;
    setState(() {
      if (!skills.any(
        (existing) => existing.toLowerCase() == value.toLowerCase(),
      )) {
        skills.add(value);
      }
      skillController.clear();
    });
  }

  Widget _craftField(
    String label,
    String value,
    ValueChanged<String> onChanged, {
    String? Function(String?)? validator,
    TextInputType? keyboard,
    FocusNode? focusNode,
    String? hint,
    bool last = false,
  }) {
    return TextFormField(
      initialValue: value,
      focusNode: focusNode,
      onChanged: (next) {
        onChanged(next);
        _queueCraftDraft();
      },
      validator: validator,
      keyboardType: keyboard,
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      onFieldSubmitted: last ? (_) => FocusScope.of(context).unfocus() : null,
      scrollPadding: const EdgeInsets.all(32),
      autocorrect: keyboard != TextInputType.emailAddress,
      decoration: craftFieldDecoration(context, label, hint: hint),
    );
  }

  Widget _contactGroup(String label, List<Widget> fields) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outline.withValues(alpha: .23)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            ...fields,
          ],
        ),
      ),
    );
  }

  Widget _craftContent() {
    switch (_craftStep) {
      case 0:
        return Form(
          key: _contactKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              _contactGroup('Required', [
                _craftField(
                  'Full name',
                  fullName,
                  (v) => fullName = v,
                  hint: 'As you want it on your CV',
                  focusNode: _nameFocus,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Enter your name' : null,
                ),
                _craftField(
                  'Email',
                  email,
                  (v) => email = v,
                  keyboard: TextInputType.emailAddress,
                  hint: 'you@example.com',
                  focusNode: _emailFocus,
                  validator: (v) => isCraftContactEmail(v ?? '')
                      ? null
                      : 'Enter a valid email address',
                ),
              ]),
              _contactGroup('Optional', [
                _craftField(
                  'Location (optional)',
                  location,
                  (v) => location = v,
                  hint: 'City and country',
                ),
                _craftField(
                  'Phone (optional)',
                  phone,
                  (v) => phone = v,
                  keyboard: TextInputType.phone,
                  last: true,
                ),
              ]),
            ],
          ),
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: () async {
                final result = await _showWorkEntryDialog();
                if (mounted && result != null) {
                  _changeCraftEntry(() {
                    workExperience.add(result);
                    _newCraftEntry = result;
                  });
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Add experience'),
            ),
            for (var i = 0; i < workExperience.length; i++)
              _entryHighlight(
                workExperience[i],
                _workCard(i, workExperience[i]),
              ),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: () async {
                final result = await _showEducationDialog();
                if (mounted && result != null) {
                  _changeCraftEntry(() {
                    education.add(result);
                    _newCraftEntry = result;
                  });
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Add education'),
            ),
            for (var i = 0; i < education.length; i++)
              _entryHighlight(education[i], _eduCard(i, education[i])),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: skillController,
              textInputAction: TextInputAction.done,
              onSubmitted: _addCraftSkill,
              decoration: craftFieldDecoration(
                context,
                'Skill',
                hint: 'e.g. Microsoft Excel',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.add),
                  tooltip: 'Add skill',
                  onPressed: () => _addCraftSkill(skillController.text),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (var i = 0; i < skills.length; i++)
                  InputChip(
                    label: Text(skills[i]),
                    onDeleted: () =>
                        _changeCraftEntry(() => skills.removeAt(i)),
                  ),
              ],
            ),
          ],
        );
    }
  }

  Widget _entryHighlight(Object entry, Widget child) {
    if (!identical(_newCraftEntry, entry) ||
        MediaQuery.disableAnimationsOf(context)) {
      return KeyedSubtree(key: ObjectKey(entry), child: child);
    }
    final tint = Theme.of(context).colorScheme.primary.withValues(alpha: .24);
    return TweenAnimationBuilder<Color?>(
      key: ObjectKey(entry),
      duration: const Duration(milliseconds: 520),
      tween: ColorTween(begin: tint, end: Colors.transparent),
      builder: (_, color, card) => DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14)),
        position: DecorationPosition.foreground,
        child: card == null
            ? const SizedBox.shrink()
            : Stack(
                children: [
                  card,
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
      child: child,
    );
  }

  Widget _buildCraftEditor(BuildContext context) {
    const headings = ['Contact details', 'Experience', 'Education', 'Skills'];
    const help = [
      'Help employers get in touch.',
      'Include jobs, internships, projects or volunteering. You can skip this.',
      'Add qualifications or training. You can skip this.',
      'Add skills relevant to the role. You can skip this.',
    ];
    const tips = [
      'Use an email address you check often. A city and country are enough; leave out your street address.',
      'No formal job yet? A class project, volunteering or helping in a family business counts.',
      'If you’re still studying, list your programme and your expected graduation date.',
      'Be specific. “Microsoft Excel: pivot tables” tells an employer more than “computer skills”.',
    ];
    const examples = [
      'Example: ama@example.com · Accra, Ghana',
      'Example: Organised check-in for 80 guests at a campus event.',
      'Example: BSc Computer Science · Expected June 2027.',
      'Example: Excel reporting · Customer service · Google Slides.',
    ];
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      appBar: AppBar(
        title: const CraftWordmark(),
        actions: [
          if (_craftStep > 0)
            IconButton(
              onPressed: _openCraftPreview,
              tooltip: 'Preview your CV',
              icon: const Icon(Icons.description_outlined),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              key: ValueKey(_craftStep),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'STEP ${_craftStep + 1} OF 4',
                          style: text.labelMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (widget.persistDraft)
                        CraftSavedPill(visible: _showSavedPill),
                    ],
                  ),
                  const SizedBox(height: 13),
                  TweenAnimationBuilder<double>(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : _craftMotion,
                    tween: Tween(
                      begin:
                          (_craftStep + 1 - _craftStepDirection).clamp(1, 4) /
                          4,
                      end: (_craftStep + 1) / 4,
                    ),
                    builder: (_, progress, _) => LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      borderRadius: BorderRadius.circular(4),
                      color: colors.primary,
                      backgroundColor: colors.primary.withValues(alpha: .14),
                      semanticsLabel: 'Editor progress',
                    ),
                  ),
                  SizedBox(height: keyboardOpen ? 16 : 24),
                  Text(
                    headings[_craftStep],
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    help[_craftStep],
                    style: text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TweenAnimationBuilder<double>(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : _craftMotion,
                    tween: Tween(begin: 1.0, end: 0.0),
                    curve: Curves.easeOut,
                    builder: (_, value, child) => Transform.translate(
                      offset: Offset(12 * value * _craftStepDirection, 0),
                      child: child,
                    ),
                    child: _craftStep == 0
                        ? _craftContent()
                        : CraftEditorPanel(
                            key: ValueKey(_craftStep),
                            title: const [
                              '',
                              'Experience entries',
                              'Education entries',
                              'Skills list',
                            ][_craftStep],
                            itemCount: [
                              0,
                              workExperience.length,
                              education.length,
                              skills.length,
                            ][_craftStep],
                            child: _craftContent(),
                          ),
                  ),
                  const SizedBox(height: 16),
                  if (!keyboardOpen && _craftStep == 1) ...[
                    OutlinedButton.icon(
                      onPressed: _openExperienceGuide,
                      icon: const Icon(Icons.edit_note_outlined),
                      label: const Text('No work experience yet?'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (!keyboardOpen)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'First CV tip',
                              style: text.labelLarge?.copyWith(
                                color: colors.primary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(tips[_craftStep], style: text.bodyMedium),
                            const SizedBox(height: 8),
                            Text(
                              examples[_craftStep],
                              style: text.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: CraftBottomBar(
        secondaryFirst: true,
        secondary: _craftStep == 0
            ? null
            : TextButton(
                onPressed: () {
                  FocusScope.of(context).unfocus();
                  setState(() {
                    _craftStepDirection = -1;
                    _newCraftEntry = null;
                    _craftStep--;
                  });
                  _queueCraftDraft();
                  _flushCraftDraft();
                },
                child: const Text('Back'),
              ),
        primary: FilledButton(
          onPressed: _advanceCraftEditor,
          child: Text(_craftStep == 3 ? 'Preview CV' : 'Continue'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.persistDraft ||
        widget.uid != null ||
        const bool.fromEnvironment('CRAFTMYCV_OFFLINE_PREVIEW')) {
      return _buildCraftEditor(context);
    }
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initial == null ? 'Create CV' : 'Edit CV'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Let’s set up your CV',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  const bool.fromEnvironment('CRAFTMYCV_OFFLINE_PREVIEW')
                      ? 'Enter your details. Add work, education or skills if you like, then preview your CV.'
                      : 'Fill in the details below. You can add work & education entries, then preview and enhance your CV with AI before saving.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.black54),
                ),

                const SizedBox(height: 16),

                _fieldLabel(context, 'Full Name'),
                TextFormField(
                  initialValue: fullName,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                  onSaved: (v) => fullName = v?.trim() ?? '',
                  textInputAction: TextInputAction.next,
                  decoration: _prettyInputDecoration(
                    context,
                    hint: 'Enter full name',
                    icon: Icons.person_outline,
                  ),
                ),
                const SizedBox(height: 12),

                _fieldLabel(context, 'Email'),
                TextFormField(
                  initialValue: email,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    final ok = RegExp(
                      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                    ).hasMatch(v.trim());
                    return ok ? null : 'Enter a valid email';
                  },
                  onSaved: (v) => email = v?.trim() ?? '',
                  textInputAction: TextInputAction.next,
                  decoration: _prettyInputDecoration(
                    context,
                    hint: 'Enter email',
                    icon: Icons.mail_outline,
                  ),
                ),
                const SizedBox(height: 12),

                _fieldLabel(context, 'Phone'),
                TextFormField(
                  initialValue: phone,
                  keyboardType: TextInputType.phone,
                  onSaved: (v) => phone = v?.trim() ?? '',
                  textInputAction: TextInputAction.next,
                  decoration: _prettyInputDecoration(
                    context,
                    hint: 'Enter phone number',
                    icon: Icons.phone_iphone,
                  ),
                ),
                const SizedBox(height: 12),

                _fieldLabel(context, 'Location'),
                TextFormField(
                  initialValue: location,
                  onSaved: (v) => location = v?.trim() ?? '',
                  textInputAction: TextInputAction.done,
                  decoration: _prettyInputDecoration(
                    context,
                    hint: 'City, Country',
                    icon: Icons.location_on_outlined,
                  ),
                ),

                _sectionTitle(context, 'Work Experience', () async {
                  final result = await _showWorkEntryDialog();
                  if (result != null) {
                    _changeCraftEntry(() => workExperience.add(result));
                  }
                }),
                if (workExperience.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 4, left: 4),
                    child: Text(
                      'No work experience added yet.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ...List.generate(
                  workExperience.length,
                  (i) => _workCard(i, workExperience[i]),
                ),

                _sectionTitle(context, 'Education', () async {
                  final result = await _showEducationDialog();
                  if (result != null) {
                    _changeCraftEntry(() => education.add(result));
                  }
                }),
                if (education.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 4, left: 4),
                    child: Text(
                      'No education added yet.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ...List.generate(
                  education.length,
                  (i) => _eduCard(i, education[i]),
                ),

                Padding(
                  padding: const EdgeInsets.only(top: 18, bottom: 8),
                  child: Row(
                    children: [
                      Text(
                        'Skills',
                        style: TextStyle(
                          color: primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () {
                          final text = skillController.text.trim();
                          if (text.isNotEmpty) {
                            setState(() {
                              skills.add(text);
                              skillController.clear();
                            });
                          }
                        },
                        icon: const Icon(Icons.add),
                        tooltip: 'Add skill',
                      ),
                    ],
                  ),
                ),
                TextField(
                  controller: skillController,
                  decoration: _prettyInputDecoration(
                    context,
                    hint: 'Enter a skill',
                    icon: Icons.sell_outlined,
                  ),
                  onSubmitted: (_) {
                    final text = skillController.text.trim();
                    if (text.isNotEmpty) {
                      setState(() {
                        skills.add(text);
                        skillController.clear();
                      });
                    }
                  },
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: skills.asMap().entries.map((e) {
                    final idx = e.key;
                    final s = e.value;
                    return InputChip(
                      label: Text(s),
                      onDeleted: () => setState(() => skills.removeAt(idx)),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 24),

                _GradientButton(
                  text: _savingCv
                      ? 'Saving…'
                      : (const bool.fromEnvironment('CRAFTMYCV_OFFLINE_PREVIEW')
                            ? 'Preview CV'
                            : 'Preview & Enhance'),
                  onPressed: _previewAndSave,
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ========= SMOL UI WIDGETS =========

class _IconBubble extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _IconBubble({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(child: Icon(icon, color: Colors.white, size: 18)),
    );
  }
}

class _GradientButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  const _GradientButton({required this.text, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    const gradient = LinearGradient(
      colors: [Color(0xFF9C27B0), Color(0xFF673AB7)],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x339C27B0),
            blurRadius: 10,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onPressed,
          child: SizedBox(
            height: 52,
            child: Center(
              child: Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
