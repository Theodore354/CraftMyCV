import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart'
    show TextFormField, Theme, showModalBottomSheet;
import 'package:flutter/services.dart';

import 'craft_brand.dart';

enum CraftEntryFocus { dates, details }

class CraftEntryFields {
  const CraftEntryFields({
    this.title = '',
    this.organization = '',
    this.start = '',
    this.end = '',
    this.details = '',
  });
  final String title, organization, start, end, details;
}

Future<CraftEntryFields?> showCraftEntrySheet(
  BuildContext context, {
  required bool education,
  CraftEntryFields? initial,
  bool creating = false,
  CraftEntryFocus? focus,
}) => showModalBottomSheet<CraftEntryFields>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => _EntrySheet(
    education: education,
    initial: initial,
    creating: creating,
    focus: focus,
  ),
);

class _EntrySheet extends StatefulWidget {
  const _EntrySheet({
    required this.education,
    this.initial,
    required this.creating,
    this.focus,
  });
  final bool creating;
  final CraftEntryFocus? focus;
  final bool education;
  final CraftEntryFields? initial;

  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  final _formKey = GlobalKey<FormState>();
  final _datesKey = GlobalKey();
  late DateTime? _start = _parse(widget.initial?.start ?? '');
  late DateTime? _end = _parse(widget.initial?.end ?? '');
  late bool _present = widget.initial?.end == 'Present';
  late bool _expected = widget.initial?.end.startsWith('Expected ') ?? false;
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _organization = TextEditingController(
    text: widget.initial?.organization,
  );
  late final _details = TextEditingController(text: widget.initial?.details);
  String? _dateError;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static String _format(DateTime date) =>
      '${_months[date.month - 1]} ${date.year}';

  static DateTime? _parse(String text) {
    final normalized = text.replaceFirst('Expected ', '').trim();
    final match = RegExp(r'^([a-zA-Z]+)\s+(\d{4})$').firstMatch(normalized);
    final yearOnly = int.tryParse(normalized);
    if (match == null) {
      return yearOnly != null && normalized.length == 4
          ? DateTime(yearOnly)
          : null;
    }
    final name = match[1]!.toLowerCase();
    final month = _months.indexWhere(
      (value) => name.startsWith(value.toLowerCase()),
    );
    return month < 0 ? null : DateTime(int.parse(match[2]!), month + 1);
  }

  @override
  void initState() {
    super.initState();
    if (widget.focus == CraftEntryFocus.dates) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _datesKey.currentContext;
        if (mounted && target != null) Scrollable.ensureVisible(target);
      });
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _organization.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool start}) async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final cap = start || !widget.education
        ? DateTime(now.year, now.month)
        : DateTime(now.year + 10, 12);
    final floor = DateTime(1950);
    var selected =
        (start ? _start : _end) ??
        (start
            ? DateTime(now.year, now.month)
            : _start ?? DateTime(now.year, now.month));
    if (selected.isAfter(cap)) selected = cap;
    if (selected.isBefore(floor)) selected = floor;
    final date = await showCupertinoModalPopup<DateTime>(
      context: context,
      builder: (popup) => Container(
        color: Theme.of(popup).colorScheme.surface,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    onPressed: () => Navigator.of(popup).pop(),
                    child: const Text('Cancel'),
                  ),
                  CupertinoButton(
                    onPressed: () => Navigator.of(popup).pop(selected),
                    child: const Text('Done'),
                  ),
                ],
              ),
              SizedBox(
                height: 205,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.monthYear,
                  initialDateTime: selected,
                  minimumDate: floor,
                  maximumDate: cap,
                  minimumYear: floor.year,
                  maximumYear: cap.year,
                  onDateTimeChanged: (value) => selected = value,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || date == null) return;
    setState(() {
      if (start) {
        _start = date;
      } else {
        _end = date;
      }
      _dateError = null;
    });
    HapticFeedback.selectionClick();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_start == null || (!_present && _end == null)) {
      setState(() => _dateError = 'Choose a start and end date.');
      return;
    }
    if (!_present && _end!.isBefore(_start!)) {
      setState(
        () => _dateError = 'The end date must be on or after the start date.',
      );
      return;
    }
    HapticFeedback.lightImpact();
    Navigator.of(context).pop(
      CraftEntryFields(
        title: _title.text.trim(),
        organization: _organization.text.trim(),
        start: _format(_start!),
        end: _present
            ? 'Present'
            : _expected
            ? 'Expected ${_format(_end!)}'
            : _format(_end!),
        details: _details.text.trim(),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool optional = false,
    bool autofocus = false,
    String? hint,
  }) => TextFormField(
    controller: controller,
    autofocus: autofocus,
    decoration: craftFieldDecoration(context, label, hint: hint),
    minLines: optional ? 2 : 1,
    maxLines: optional ? 4 : 1,
    scrollPadding: const EdgeInsets.all(28),
    textInputAction: optional ? TextInputAction.newline : TextInputAction.next,
    validator: optional
        ? null
        : (value) => value == null || value.trim().isEmpty
              ? 'Enter ${label.toLowerCase()}'
              : null,
  );

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final colors = Theme.of(context).colorScheme;
    final type = Theme.of(context).textTheme;
    final noun = widget.education ? 'education' : 'experience';
    return CupertinoTheme(
      data: CupertinoThemeData(
        brightness: Theme.of(context).brightness,
        primaryColor: colors.primary,
        primaryContrastingColor: colors.onPrimary,
      ),
      child: SafeArea(
        top: false,
        child: AnimatedPadding(
          duration: media.disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 150),
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: media.size.height * .75),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      children: [
                        Text(
                          widget.initial == null || widget.creating
                              ? 'Add $noun'
                              : 'Edit $noun',
                          style: type.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Add the basics, then describe what you did.',
                          style: type.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _field(
                          _title,
                          widget.education ? 'Qualification' : 'Role',
                          hint: widget.education
                              ? 'e.g. Diploma in Marketing'
                              : 'e.g. Volunteer coordinator',
                        ),
                        const SizedBox(height: 14),
                        _field(
                          _organization,
                          widget.education ? 'School' : 'Organisation',
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Dates',
                          key: _datesKey,
                          style: type.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        CupertinoListSection.insetGrouped(
                          margin: EdgeInsets.zero,
                          backgroundColor: colors.surface,
                          children: [
                            CupertinoListTile(
                              title: const Text('Start date'),
                              additionalInfo: Text(
                                _start == null ? 'Choose' : _format(_start!),
                              ),
                              trailing: const CupertinoListTileChevron(),
                              onTap: () => _pickDate(start: true),
                            ),
                            if (!_present)
                              CupertinoListTile(
                                title: Text(
                                  _expected
                                      ? 'Expected graduation'
                                      : 'End date',
                                ),
                                additionalInfo: Text(
                                  _end == null ? 'Choose' : _format(_end!),
                                ),
                                trailing: const CupertinoListTileChevron(),
                                onTap: () => _pickDate(start: false),
                              ),
                            CupertinoListTile(
                              title: Text(
                                widget.education
                                    ? 'Still studying'
                                    : 'Current role',
                              ),
                              trailing: CupertinoSwitch(
                                value: widget.education ? _expected : _present,
                                onChanged: (value) {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    if (widget.education) {
                                      _expected = value;
                                    } else {
                                      _present = value;
                                    }
                                    _dateError = null;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                        if (_dateError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                _dateError!,
                                style: TextStyle(color: colors.error),
                              ),
                            ),
                          ),
                        const SizedBox(height: 18),
                        _field(
                          _details,
                          'Details (optional)',
                          optional: true,
                          hint: 'Put each achievement on its own line.',
                          autofocus: widget.focus == CraftEntryFocus.details,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 5, 20, 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CupertinoButton.filled(
                          borderRadius: BorderRadius.circular(12),
                          onPressed: _save,
                          child: Text(
                            (widget.initial == null || widget.creating)
                                ? 'Add $noun'
                                : 'Save changes',
                            style: TextStyle(
                              color: colors.onPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (media.viewInsets.bottom == 0)
                          CupertinoButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Cancel'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
