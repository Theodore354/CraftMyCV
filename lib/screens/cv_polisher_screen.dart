import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/change_suggestion.dart';
import '../models/cv_model.dart';
import '../models/polish_profile.dart';
import '../services/ai_service.dart';
import '../utils/ai_cv_text.dart';
import 'review_changes_screen.dart';

typedef PolishRequest = Future<List<ChangeSuggestion>> Function(String text);

class PolishCVScreen extends StatefulWidget {
  const PolishCVScreen({super.key, this.cv, this.request});
  final CvModel? cv;
  final PolishRequest? request;

  @override
  State<PolishCVScreen> createState() => _PolishCVScreenState();
}

class _PolishCVScreenState extends State<PolishCVScreen> {
  late final _text = TextEditingController(
    text: widget.cv == null ? '' : aiBodyFromCv(widget.cv!),
  );
  bool _busy = false;
  String? _message;
  bool get _available => widget.request != null || AiService.polishAvailable;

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
    if (_busy || !_available) return;
    final text = redactAiContacts(_text.text, cv: widget.cv);
    if (text.replaceAll('[redacted]', '').trim().length < 15 ||
        text.length > 8000) {
      setState(() => _message = 'Enter 15–8,000 characters of CV content.');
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
                'Remove any personal details before sending.',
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
    if (!mounted || confirmed != true || _busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final proposals = groundedAiSuggestions(text, await _request(text));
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
      final reviewed = applyReviewedAiSuggestions(text, accepted);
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
    return Scaffold(
      appBar: AppBar(title: const Text('Enhance CV')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Improve the wording',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Add your experience, education, or skills. Leave out your name, '
              'address and contact details. You choose which edits to use.',
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _text,
              enabled: !_busy,
              minLines: 7,
              maxLines: 14,
              maxLength: 8000,
              decoration: const InputDecoration(
                labelText: 'CV text',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() => _message = null),
            ),
            if (!_available)
              const Text(
                'AI is not available in this build. Your CV stays on this device.',
              ),
            if (_message != null)
              Semantics(liveRegion: true, child: Text(_message!)),
            const SizedBox(height: 12),
            if (_busy)
              const LinearProgressIndicator(
                semanticsLabel: 'Getting AI suggestions',
              ),
            FilledButton(
              onPressed: _busy || !_available || _text.text.trim().isEmpty
                  ? null
                  : _review,
              child: Text(
                _busy ? 'Getting suggestions…' : 'Review text to send',
              ),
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
