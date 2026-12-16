import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firestore_service.dart';

import 'package:file_picker/file_picker.dart';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoActivityIndicator;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../models/craft_sample_cv.dart';
import '../models/index.dart';
import '../services/pdf_service.dart';
import '../widgets/craft_brand.dart';
import '../widgets/craft_document_tile.dart';
import '../widgets/craft_template_picker.dart';
import 'cv_form_screen.dart';
import 'cv_polisher_screen.dart';
import '../services/ai_service.dart';

class CraftPdfScreen extends StatefulWidget {
  const CraftPdfScreen({
    super.key,
    required this.cv,
    this.uid,
    this.allowCloudSave = false,
    this.sample = false,
    this.paperTransition,
  });
  final String? uid;
  final bool allowCloudSave;
  final bool sample;
  final Object? paperTransition;
  final CvModel cv;
  @override
  State<CraftPdfScreen> createState() => _CraftPdfScreenState();
}

class _DisplayPdf {
  const _DisplayPdf(this.template, this.bytes, this.pages);
  final String template;
  final Uint8List bytes;
  final List<Uint8List> pages;
}

class _CraftPdfScreenState extends State<CraftPdfScreen> {
  bool _savingCloud = false;
  Future<void> _saveCloud() async {
    if (_savingCloud) return;
    setState(() => _savingCloud = true);
    try {
      final uid = widget.uid;
      if (uid == null || FirebaseAuth.instance.currentUser?.uid != uid) {
        throw StateError('Account changed');
      }
      await FirestoreService.upsertCv(
        uid,
        widget.cv.copyWith(templateId: _template),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _savingCloud = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not save CV. Check your connection and try again.',
            ),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Saved to My CVs')));
    Navigator.pop(context, true);
  }

  late String _template = craftTemplates.containsKey(widget.cv.templateId)
      ? widget.cv.templateId
      : 'default';
  final _thumbnails = <String, Future<Uint8List>>{};
  _DisplayPdf? _display;
  String? _loadingTemplate;
  bool _exporting = false;
  bool _savedPdf = false;
  Timer? _exportFeedbackTimer;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _render(_template);
  }

  Future<Uint8List> _thumbnail(String id) {
    return _thumbnails.putIfAbsent(id, () async {
      try {
        final bytes = await PdfService.generatePdfFromCv(
          craftSampleCv,
          templateId: id,
        );
        final png = await Printing.raster(
          bytes,
          pages: const [0],
          dpi: 40,
        ).first;
        return await png.toPng();
      } catch (_) {
        _thumbnails.remove(id);
        rethrow;
      }
    });
  }

  Future<void> _render(String id) async {
    setState(() {
      _loadingTemplate = id;
      _failed = false;
    });
    try {
      final bytes = await PdfService.generatePdfFromCv(
        widget.cv,
        templateId: id,
      );
      final pages = <Uint8List>[];
      await for (final raster in Printing.raster(bytes, dpi: 110)) {
        if (!mounted || _loadingTemplate != id) return;
        pages.add(await raster.toPng());
      }
      if (pages.isEmpty) throw StateError('No PDF pages');
      if (!mounted || _loadingTemplate != id) return;
      await precacheImage(MemoryImage(pages.first), context);
      if (!mounted || _loadingTemplate != id) return;
      setState(() {
        _template = id;
        _display = _DisplayPdf(id, bytes, pages);
        _loadingTemplate = null;
      });
    } catch (_) {
      if (!mounted || _loadingTemplate != id) return;
      setState(() {
        _failed = true;
        _loadingTemplate = null;
      });
      if (_display != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not load that template. The previous one is still selected.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _choose() async {
    final selection = await pickCraftTemplate(
      context,
      selected: _template,
      thumbnail: _thumbnail,
    );
    if (!mounted || selection == null || selection == _template) return;
    HapticFeedback.selectionClick();
    await _render(selection);
  }

  String _pdfFileName() {
    final name = widget.cv.fullName
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return '${name.isEmpty ? 'CraftMyCV' : name}-${craftTemplates[_template]}-CV.pdf';
  }

  @override
  void dispose() {
    _exportFeedbackTimer?.cancel();
    super.dispose();
  }

  Future<void> _savePdf() async {
    final display = _display;
    if (_exporting || _loadingTemplate != null || display == null) return;
    _exportFeedbackTimer?.cancel();
    setState(() {
      _exporting = true;
      _savedPdf = false;
    });
    HapticFeedback.lightImpact();
    try {
      final savedPath = await FilePicker.platform.saveFile(
        fileName: _pdfFileName(),
        bytes: display.bytes,
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (!mounted || savedPath == null || savedPath.isEmpty) return;
      setState(() => _savedPdf = true);
      HapticFeedback.selectionClick();
      _exportFeedbackTimer = Timer(const Duration(milliseconds: 2300), () {
        if (mounted) setState(() => _savedPdf = false);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save the PDF. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _sharePdf() async {
    final display = _display;
    if (display == null || _exporting || _loadingTemplate != null) return;
    try {
      await Printing.sharePdf(bytes: display.bytes, filename: _pdfFileName());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the share sheet. Please try again.'),
          ),
        );
      }
    }
  }

  void _zoom(_DisplayPdf display) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Read CV')),
          body: PdfPreview(
            build: (_) async => display.bytes,
            initialPageFormat: PdfPageFormat.a4,
            useActions: false,
            allowPrinting: false,
            allowSharing: false,
            canChangePageFormat: false,
            canChangeOrientation: false,
            canDebug: false,
          ),
        ),
      ),
    );
  }

  Widget _paperHero(BuildContext context, Widget child) {
    final tag = widget.paperTransition;
    if (tag == null || MediaQuery.disableAnimationsOf(context)) return child;
    return Hero(
      tag: tag,
      flightShuttleBuilder: (context, animation, direction, from, to) =>
          LayoutBuilder(
            builder: (_, limits) => Center(
              child: CraftDocumentPaper(
                width: math
                    .min(limits.maxWidth, limits.maxHeight * .707)
                    .clamp(1.0, 560.0),
              ),
            ),
          ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final display = _display;
    final colors = Theme.of(context).colorScheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 170);
    return PopScope<bool>(
      canPop: !_savingCloud,
      child: AbsorbPointer(
        absorbing: _savingCloud,
        child: Scaffold(
          appBar: AppBar(
            centerTitle: false,
            titleSpacing: 4,
            title: Text(
              widget.sample ? 'Example CV' : 'CV preview',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            titleTextStyle: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            actions: [
              if (!widget.sample &&
                  widget.uid != null &&
                  AiService.polishAvailable)
                IconButton(
                  tooltip: 'Enhance with AI',
                  icon: const Icon(Icons.auto_fix_high),
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => PolishCVScreen(cv: widget.cv),
                    ),
                  ),
                ),
              TextButton.icon(
                onPressed: _loadingTemplate != null || _exporting
                    ? null
                    : _choose,
                icon: const Icon(Icons.grid_view_rounded, size: 17),
                label: Text(craftTemplates[_template]!),
              ),
              if (!widget.sample)
                IconButton(
                  onPressed:
                      display == null || _exporting || _loadingTemplate != null
                      ? null
                      : _sharePdf,
                  icon: const Icon(Icons.ios_share_outlined),
                  tooltip: 'Share PDF',
                ),
              const SizedBox(width: 4),
            ],
          ),
          body: _paperHero(
            context,
            display == null
                ? Center(
                    child: _failed
                        ? TextButton(
                            onPressed: () => _render(_template),
                            child: const Text('Retry CV preview'),
                          )
                        : const CupertinoActivityIndicator(),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final width = math.min(
                        560.0,
                        math.min(
                          constraints.maxWidth - 28,
                          math.max(140.0, (constraints.maxHeight - 58) * .707),
                        ),
                      );
                      return Stack(
                        children: [
                          AnimatedSwitcher(
                            duration: duration,
                            child: Column(
                              key: ValueKey(display.template),
                              children: [
                                Expanded(
                                  child: ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      8,
                                      14,
                                      8,
                                    ),
                                    itemCount: display.pages.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (_, i) => Center(
                                      child: Semantics(
                                        label:
                                            'CV page ${i + 1} of ${display.pages.length}',
                                        button: true,
                                        child: GestureDetector(
                                          onTap: () => _zoom(display),
                                          child: CraftDocumentPaper(
                                            width: width,
                                            image: Image.memory(
                                              display.pages[i],
                                              fit: BoxFit.contain,
                                              excludeFromSemantics: true,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () => _zoom(display),
                                  icon: const Icon(Icons.zoom_in, size: 18),
                                  label: const Text('Read full size'),
                                ),
                              ],
                            ),
                          ),
                          if (_loadingTemplate != null)
                            Align(
                              alignment: Alignment.topCenter,
                              child: LinearProgressIndicator(
                                color: colors.primary,
                                minHeight: 3,
                                semanticsLabel: 'Loading template',
                              ),
                            ),
                        ],
                      );
                    },
                  ),
          ),
          bottomNavigationBar: widget.sample
              ? CraftBottomBar(
                  primary: FilledButton(
                    onPressed: () => CvFormScreen.openLocal(
                      context,
                      uid: widget.uid,
                      replace: true,
                    ),
                    child: const Text('Start my own CV'),
                  ),
                )
              : CraftBottomBar(
                  primary: FilledButton.icon(
                    onPressed:
                        _exporting ||
                            _loadingTemplate != null ||
                            display == null
                        ? null
                        : _savePdf,
                    icon: AnimatedSwitcher(
                      duration: duration,
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: Tween(begin: .8, end: 1.0).animate(animation),
                        child: child,
                      ),
                      child: Icon(
                        _savedPdf
                            ? Icons.check_circle_outline
                            : Icons.download_outlined,
                        key: ValueKey(_savedPdf),
                      ),
                    ),
                    label: AnimatedSwitcher(
                      duration: duration,
                      child: Text(
                        _savedPdf
                            ? 'Saved to Files'
                            : _exporting
                            ? 'Saving PDF…'
                            : 'Save PDF',
                        key: ValueKey((_savedPdf, _exporting)),
                      ),
                    ),
                  ),
                  secondary: widget.allowCloudSave
                      ? TextButton.icon(
                          onPressed:
                              _savingCloud ||
                                  _loadingTemplate != null ||
                                  _exporting
                              ? null
                              : _saveCloud,
                          icon: const Icon(Icons.cloud_upload_outlined),
                          label: Text(
                            _savingCloud ? 'Saving…' : 'Save to My CVs',
                          ),
                        )
                      : TextButton(
                          onPressed: () => widget.paperTransition == null
                              ? Navigator.pop(context)
                              : CvFormScreen.openLocal(
                                  context,
                                  uid: widget.uid,
                                  replace: true,
                                ),
                          child: const Text('Edit details'),
                        ),
                ),
        ),
      ),
    );
  }
}
