import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/change_suggestion.dart';
import '../models/cv_model.dart';
import '../models/polish_profile.dart';
import '../services/ai_service.dart';
import '../services/cv_document_import.dart';
import '../utils/ai_cv_text.dart';
import '../utils/imported_cv_review.dart';
import 'review_changes_screen.dart';

typedef PolishRequest = Future<List<ChangeSuggestion>> Function(String text);

class PolishCVScreen extends StatefulWidget {
  const PolishCVScreen({
    super.key,
    this.cv,
    this.request,
    this.importCv = pickCvDocument,
    this.allowAi = true,
  });
  final CvModel? cv;
  final PolishRequest? request;
  final ImportCv importCv;
  final bool allowAi;

  @override
  State<PolishCVScreen> createState() => _PolishCVScreenState();
}

class _PolishCVScreenState extends State<PolishCVScreen> {
  late final _text = TextEditingController(
    text: widget.cv == null ? '' : aiBodyFromCv(widget.cv!),
  );
  bool _busy = false;
  String? _message;
  bool _reading = false;
  String? _fileName;
  ImportedCvReview? _report;
  bool get _available =>
      widget.request != null || (widget.allowAi && AiService.polishAvailable);
  bool get _working => _busy || _reading;

  Future<void> _importFile() async {
    if (_working) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _reading = true;
      _message = null;
    });
    try {
      final cv = await widget.importCv();
      if (!mounted || cv == null) return;
      setState(() => _reading = false);
      if (_text.text.trim().isNotEmpty) {
        final replace = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Replace the text in this review?'),
            content: const Text('Your original files won’t be changed.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep current text'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Use imported text'),
              ),
            ],
          ),
        );
        if (!mounted || replace != true) return;
      }
      setState(() {
        _text.text = cv.text;
        _fileName = cv.name;
        _report = null;
      });
    } on CvImportException catch (error) {
      if (mounted) setState(() => _message = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _message =
              'Couldn’t open this file. Try another or paste the text.',
        );
      }
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  void _check() {
    FocusScope.of(context).unfocus();
    setState(() {
      _message = null;
      _report = checkImportedCv(_text.text);
    });
  }

  Future<void> _applyLocalEdits(ImportedCvReview report) async {
    final accepted = await Navigator.push<List<ChangeSuggestion>>(
      context,
      MaterialPageRoute(
        builder: (_) => ReviewChangesScreen(suggestions: report.edits),
      ),
    );
    if (!mounted || accepted == null || accepted.isEmpty) return;
    setState(() {
      _text.text = applyReviewedAiSuggestions(_text.text, accepted);
      _report = checkImportedCv(_text.text);
      _message =
          'Selected edits applied here. Your original file is unchanged.';
    });
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _text.text));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('CV text copied')));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<List<ChangeSuggestion>> _request(String text) =>
      widget.request?.call(text) ??
      AiService.draftChanges(
        rawText: text,
        profile: const PolishProfile(
          role: 'Job applicant',
          industry: 'General',
          seniority: 'Not specified',
          tone: 'Clear and concise',
        ),
        areas: const ['Summary', 'Experience', 'Education', 'Skills'],
        userInstruction: 'Improve wording only; do not add facts.',
      );

  Future<void> _review() async {
    if (_working || !_available) return;
    final original = _text.text;
    final text = redactAiContacts(original, cv: widget.cv);
    if (text.replaceAll('[redacted]', '').trim().length < 15 ||
        text.length > 8000) {
      setState(
        () => _message =
            'For AI, use 15–8,000 characters. You can still check the full text on your phone.',
      );
      return;
    }

    FocusScope.of(context).unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Review what you’re sending'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Only the text below will be shared with the AI service. '
                'Your document is not shared. Names and other details may still appear. Go back to remove anything you don’t want to send.',
              ),
              const SizedBox(height: 12),
              SelectableText(text),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Get suggestions'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _working || original != _text.text) {
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final proposals = groundedAiSuggestions(
        original,
        groundedAiSuggestions(text, await _request(text)),
      );
      if (!mounted) return;
      if (proposals.isEmpty) {
        setState(
          () => _message =
              'No usable edits were suggested. Your CV is unchanged.',
        );
        return;
      }
      final accepted = await Navigator.push<List<ChangeSuggestion>>(
        context,
        MaterialPageRoute(
          builder: (_) => ReviewChangesScreen(suggestions: proposals),
        ),
      );
      if (!mounted || accepted == null || accepted.isEmpty) return;
      final reviewed = applyReviewedAiSuggestions(original, accepted);
      setState(() {
        _text.text = reviewed;
        _report = null;
      });
      await Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => _ReviewedCvText(text: reviewed)),
      );
    } on AiUnavailableException catch (error) {
      if (mounted) setState(() => _message = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = 'Couldn’t get suggestions. Your CV is unchanged.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasText = _text.text.trim().isNotEmpty;
    final report = _report;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Enhance CV')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Review an existing CV', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text(
              'Import a PDF, Word (.docx), or text file, or paste your CV. '
              'Check the wording below. The original file and layout won’t change.',
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _working ? null : _importFile,
              icon: const Icon(Icons.attach_file),
              label: Text(_reading ? 'Reading file…' : 'Choose CV file'),
            ),
            if (_fileName != null)
              Text(
                _fileName!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            if (_reading)
              const LinearProgressIndicator(semanticsLabel: 'Reading CV file'),
            const SizedBox(height: 12),
            TextField(
              controller: _text,
              enabled: !_working,
              minLines: 5,
              maxLines: 10,
              maxLength: maxImportedCvText,
              decoration: const InputDecoration(
                labelText: 'CV text',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {
                _message = null;
                _report = null;
              }),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _working || !hasText ? null : _check,
              child: const Text('Check CV on this device'),
            ),
            if (report != null) ...[
              const SizedBox(height: 12),
              Text('What to check', style: theme.textTheme.titleMedium),
              if (report.findings.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('No issues flagged by these basic checks.'),
                ),
              for (final finding in report.findings)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('• $finding'),
                ),
              const SizedBox(height: 8),
              const Text(
                'Basic checks can’t guarantee how an employer will screen your CV.',
              ),
              if (report.edits.isNotEmpty)
                OutlinedButton(
                  onPressed: _working ? null : () => _applyLocalEdits(report),
                  child: Text('Review spelling edits (${report.edits.length})'),
                ),
            ],
            if (_message != null) ...[
              const SizedBox(height: 8),
              Semantics(liveRegion: true, child: Text(_message!)),
            ],
            if (hasText)
              TextButton(
                onPressed: _working ? null : _copy,
                child: const Text('Copy CV text'),
              ),
            if (_available) ...[
              if (_busy)
                const LinearProgressIndicator(
                  semanticsLabel: 'Getting AI suggestions',
                ),
              OutlinedButton(
                onPressed: _working || !hasText ? null : _review,
                child: Text(
                  _busy ? 'Getting suggestions…' : 'Review text to send',
                ),
              ),
            ] else
              const Text(
                'AI suggestions are off. Importing and checking stay on this device.',
              ),
          ],
        ),
      ),
    );
  }
}

class _ReviewedCvText extends StatelessWidget {
  const _ReviewedCvText({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reviewed CV text')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Your original CV has not been changed. Copy the wording you want to use.',
          ),
          const SizedBox(height: 16),
          SelectableText(text),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Reviewed text copied')),
              );
            },
            child: const Text('Copy reviewed text'),
          ),
        ],
      ),
    ),
  );
}
