import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import '../models/analysis_response.dart';
import '../services/api_service.dart';
import '../widgets/scanner_console.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final ApiService _apiService = ApiService();
  final List<File> _images = [];
  AnalysisResponse? _result;
  bool _isAnalyzing = false;
  bool _pickerOpen = false;
  bool _picking = false;
  String? _errorMessage;

  static const lime = ScannerConsole.lime;
  static const cyan = ScannerConsole.cyan;
  static const ink = ScannerConsole.ink;
  static const white = Color(0xfff3f1f7);
  static const yellow = Color(0xffffd85b);
  static const red = Color(0xffff7070);

  TextStyle pixel(double size, [Color color = white]) =>
      ScannerConsole.arcade(size, color);

  void _openPicker() {
    if (_images.length >= 3 || _picking || _isAnalyzing) return;
    setState(() => _pickerOpen = true);
  }

  Future<void> _choose(bool camera) async {
    if (_picking || _images.length >= 3) return;
    setState(() {
      _pickerOpen = false;
      _picking = true;
    });
    try {
      if (camera) {
        await _pickFromCamera();
      } else {
        await _pickFromGallery();
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<bool> _ensureCameraPermission() async {
    var status = await Permission.camera.status;

    if (status.isGranted) return true;

    if (status.isDenied) {
      status = await Permission.camera.request();
    }

    if (status.isGranted) return true;
    if (!mounted) return false;

    final permanentlyDenied = status.isPermanentlyDenied || status.isRestricted;

    final shouldContinue = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          permanentlyDenied ? 'CAMERA ACCESS BLOCKED' : 'CAMERA PERMISSION',
          style: AppTypography.arcade(fontSize: 12, color: AppColors.neonGreen),
        ),
        content: Text(
          permanentlyDenied
              ? 'Camera access is disabled for SaarAI. Enable it in app settings to take food photos.'
              : 'SaarAI needs camera access so you can take a photo of your food.',
          style: AppTypography.bodySecondary,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('CANCEL', style: AppTypography.arcade(fontSize: 9)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              permanentlyDenied ? 'OPEN SETTINGS' : 'TRY AGAIN',
              style: AppTypography.arcade(
                fontSize: 9,
                color: AppColors.neonGreen,
              ),
            ),
          ),
        ],
      ),
    );

    if (shouldContinue != true || !mounted) return false;

    if (permanentlyDenied) {
      await openAppSettings();
      return false;
    }

    status = await Permission.camera.request();
    if (status.isGranted) return true;

    if (mounted) {
      _showMessage('Camera permission was not granted.');
    }
    return false;
  }

  Future<void> _pickFromCamera() async {
    if (_images.length >= 3 || !await _ensureCameraPermission() || !mounted) {
      return;
    }

    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );

      if (image == null || !mounted) return;

      setState(() {
        _images.add(File(image.path));
        _result = null;
        _errorMessage = null;
      });
    } catch (error) {
      _showMessage('Unable to access the camera.');
    }
  }

  Future<void> _pickFromGallery() async {
    if (_images.length >= 3) return;
    try {
      final selectedImages = await _imagePicker.pickMultiImage(
        imageQuality: 90,
      );

      if (selectedImages.isEmpty || !mounted) return;

      final remainingSlots = 3 - _images.length;

      setState(() {
        _images.addAll(
          selectedImages.take(remainingSlots).map((image) => File(image.path)),
        );

        _result = null;
        _errorMessage = null;
      });

      if (selectedImages.length > remainingSlots) {
        _showMessage('Only 3 images can be analyzed at once.');
      }
    } catch (error) {
      _showMessage('Unable to access the gallery.');
    }
  }

  void _removeImage(int index) {
    setState(() {
      _images.removeAt(index);
      _result = null;
      _errorMessage = null;
    });
  }

  Future<void> _analyze() async {
    if (_images.isEmpty || _isAnalyzing) return;

    setState(() {
      _isAnalyzing = true;
      _result = null;
      _errorMessage = null;
    });

    try {
      final result = await _apiService.analyzeImages(List<File>.of(_images));

      if (!mounted) return;

      setState(() {
        _result = result;
        _isAnalyzing = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isAnalyzing = false;
        _errorMessage = _friendlyError(error);
      });
    }
  }

  String _friendlyError(Object error) {
    if (error is ApiException) {
      if (error.statusCode >= 500) {
        return 'The scanner is temporarily unavailable.\nPlease try again.';
      }

      return error.message;
    }

    return 'Something went wrong.\nPlease try again.';
  }

  void _reset() {
    setState(() {
      _pickerOpen = false;
      _images.clear();
      _result = null;
      _errorMessage = null;
      _isAnalyzing = false;
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: AppTypography.bodySecondary),
        backgroundColor: AppColors.surfaceLight,
      ),
    );
  }

  Future<void> _openPrivacyPolicy() async {
    final uri = Uri.parse('https://davehrsh.github.io/SaarAI/privacy-policy/');

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

    if (!opened && mounted) {
      _showMessage('Unable to open the privacy policy.');
    }
  }


  @override
  Widget build(BuildContext context) {
    final result = _result;
    return PopScope(
      canPop: !_pickerOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _pickerOpen) setState(() => _pickerOpen = false);
      },
      child: Scaffold(
        backgroundColor: ScannerConsole.pink,
        body: SafeArea(
          child: ScannerConsole(
            display: Stack(
              fit: StackFit.expand,
              children: [
                if (result != null)
                  _results(result)
                else if (_isAnalyzing)
                  _loading()
                else
                  _scanner(),
                if (_pickerOpen) ...[
                  ModalBarrier(
                    color: const Color(0x33041c28),
                    dismissible: true,
                    onDismiss: () => setState(() => _pickerOpen = false),
                  ),
                  Align(alignment: Alignment.bottomCenter, child: _picker()),
                ],
              ],
            ),
            action: _isAnalyzing || _pickerOpen
                ? null
                : ConsoleAction(
                    label: result != null
                        ? 'SCAN ANOTHER'
                        : _images.isEmpty ? 'ADD IMAGES' : 'SCAN',
                    icon: result != null
                        ? Icons.refresh
                        : _images.isEmpty ? Icons.camera_alt_outlined : Icons.bolt,
                    onPressed: result != null
                        ? _reset
                        : _images.isEmpty ? _openPicker : () {
                            if (!_picking) _analyze();
                          },
                  ),
          ),
        ),
      ),
    );
  }

  Widget _heading(String title) => Column(
    children: [
      Row(children: [
        const SizedBox(
          width: 35, height: 22,
          child: ConsoleSprite(source: Rect.fromLTWH(0, 159, 27, 13)),
        ),
        Expanded(
          child: Text(title, textAlign: TextAlign.center, style: pixel(11)),
        ),
        const SizedBox(
          width: 35, height: 22,
          child: ConsoleSprite(source: Rect.fromLTWH(0, 159, 27, 13)),
        ),
      ]),
      const SizedBox(height: 10),
      Container(height: 4, width: double.infinity, color: lime),
    ],
  );

  Widget _terrain() => const SizedBox(
    height: 36,
    width: double.infinity,
    child: ConsoleSprite(source: Rect.fromLTWH(0, 120, 153, 36), fit: BoxFit.fill),
  );

  /// Keeps the decorative terrain at the display's foot on tall screens and
  /// allows content to scroll on short devices or with large accessibility text.
  Widget _scene(Widget Function(BoxConstraints) content) => LayoutBuilder(
    builder: (context, bounds) => Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey(_isAnalyzing ? 'loading' : 'scanner'),
            padding: const EdgeInsets.all(12),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: (bounds.maxHeight - 60).clamp(0.0, double.infinity).toDouble()),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: content(bounds),
                ),
              ),
            ),
          ),
        ),
        _terrain(),
      ],
    ),
  );

  Widget _scanner() => _scene((bounds) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      _heading('FOOD SCANNER'),
      const SizedBox(height: 22),
      Text('READY PLAYER 1', textAlign: TextAlign.center, style: pixel(13, yellow)),
      const SizedBox(height: 18),
      Text('SCAN YOUR FOOD', textAlign: TextAlign.center, style: pixel(19)),
      const SizedBox(height: 12),
      Text('UPLOAD 1–3 IMAGES OF A FOOD PRODUCT',
        textAlign: TextAlign.center,
        style: AppTypography.bodySecondary.copyWith(fontWeight: FontWeight.w600)),
      const SizedBox(height: 20),
      if (_images.isEmpty)
        SizedBox(
          height: (bounds.maxHeight * .36).clamp(100.0, 300.0).toDouble(),
          child: const ConsoleSprite(source: Rect.fromLTWH(0, 39, 131, 79)),
        )
      else ...[
        _imageTiles(),
        const SizedBox(height: 12),
        Text('${_images.length} / 3 IMAGES',
          textAlign: TextAlign.center, style: pixel(11)),
        const SizedBox(height: 16),
        Text(
          'Selected photos are sent to our backend and a third-party AI service for analysis. Avoid personal or sensitive information in photos.',
          textAlign: TextAlign.center,
          style: AppTypography.bodySecondary.copyWith(fontSize: 12, color: white),
        ),
      ],
      if (_errorMessage != null) ...[
        const SizedBox(height: 16),
        PixelPanel(
          border: red,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Text('SCAN ERROR', style: pixel(11, red)),
              const SizedBox(height: 8),
              Text(_errorMessage!, textAlign: TextAlign.center, style: AppTypography.bodySecondary),
            ]),
          ),
        ),
      ],
    ],
  ));

  Widget _imageTiles() {
    final count = _images.length + (_images.length < 3 ? 1 : 0);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: i == _images.length
                  ? Semantics(
                      button: true,
                      label: 'Add another image',
                      child: InkWell(
                        onTap: _openPicker,
                        child: CustomPaint(
                          painter: const _DashedTile(),
                          child: const Center(child: Icon(Icons.add, size: 42, color: lime)),
                        ),
                      ),
                    )
                  : PixelPanel(
                      border: lime,
                      child: Stack(fit: StackFit.expand, children: [
                        Image.file(_images[i], fit: BoxFit.cover),
                        Align(
                          alignment: Alignment.topRight,
                          child: Material(
                            color: ink,
                            child: IconButton(
                              tooltip: 'Remove image ${i + 1}',
                              onPressed: () => _removeImage(i),
                              icon: const Icon(Icons.close, color: red),
                            ),
                          ),
                        ),
                      ]),
                    ),
            ),
          ),
        ],
      ],
    );
  }

  // One entry point. Use the platform photo picker instead of requesting
  // unrestricted gallery access; camera is the first tile in this menu.
  Widget _picker() => Padding(
    padding: const EdgeInsets.all(8),
    child: PixelPanel(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: Text('ADD IMAGES', style: pixel(11, lime))),
            IconButton(
              tooltip: 'Close photo picker',
              onPressed: () => setState(() => _pickerOpen = false),
              icon: const Icon(Icons.close),
            ),
          ]),
          Row(children: [
            Expanded(child: _pickerTile(Icons.camera_alt_outlined, 'CAMERA', () => _choose(true))),
            const SizedBox(width: 10),
            Expanded(child: _pickerTile(Icons.photo_library_outlined, 'PHOTOS', () => _choose(false))),
          ]),
        ]),
      ),
    ),
  );

  Widget _pickerTile(IconData icon, String label, VoidCallback onTap) => PixelPanel(
    border: lime,
    child: Material(
      color: ink,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: lime, size: 30),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center, style: pixel(10, lime)),
          ]),
        ),
      ),
    ),
  );

  Widget _loading() => _scene((bounds) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading('FOOD SCANNER'),
      const SizedBox(height: 24),
      Text('ANALYZING YOUR FOOD...', textAlign: TextAlign.center, style: pixel(20, cyan)),
      const SizedBox(height: 24),
      SizedBox(
        height: (bounds.maxHeight * .42).clamp(100.0, 350.0).toDouble(),
        child: _ScanAnimation(image: _images.first),
      ),
      const SizedBox(height: 24),
      PixelPanel(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            const Icon(Icons.hourglass_top, color: yellow, size: 26),
            const SizedBox(width: 12),
            Expanded(child: Text('PROCESSING NUTRITIONAL DATA...', style: pixel(10))),
          ]),
        ),
      ),
    ],
  ));

  Widget _results(AnalysisResponse data) => Scrollbar(
    child: SingleChildScrollView(
      key: const ValueKey('results'),
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _heading('FOOD SCANNER'),
        const SizedBox(height: 16),
        Text('FINAL SCORE', textAlign: TextAlign.center, style: pixel(18, cyan)),
        const SizedBox(height: 12),
        _panel(
          'PRODUCT / BRAND',
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(data.productName ?? 'Unknown product', style: AppTypography.body.copyWith(fontWeight: FontWeight.bold)),
            Text(data.brand ?? 'Unknown brand', style: AppTypography.bodySecondary),
          ]),
        ),
        _score(data),
        if (!data.isFoodProduct) _panel('NOT A FOOD PRODUCT',
          const Text('Try scanning a readable food product label.'), color: yellow),
        if (data.positiveFactors.isNotEmpty) _list('POSITIVE FACTORS', data.positiveFactors, lime),
        if (data.negativeFactors.isNotEmpty) _list('NEGATIVE FACTORS', data.negativeFactors, red),
        if (data.foodCategory?.isNotEmpty == true) _panel('CATEGORY', Text(data.foodCategory!)),
        if (data.scoreFactors.isNotEmpty) _list('SCORE FACTORS', data.scoreFactors, const Color(0xffffa35c)),
        if (data.allergens.isNotEmpty) _list('ALLERGENS', data.allergens, red),
        if (data.ingredients.isNotEmpty) _list('INGREDIENTS', data.ingredients, cyan),
        _panel('CONFIDENCE', Text(data.confidence.toUpperCase())),
        if (data.missingInformation.isNotEmpty) _list('MISSING INFORMATION', data.missingInformation, yellow),
        const SizedBox(height: 12),
        Text(
          'AI-generated scores and allergen information may be inaccurate. Always check the original product label, especially for allergies. SaarAI is not a medical device and does not diagnose, treat, cure, or prevent medical conditions. Consult a healthcare professional for medical advice.',
          textAlign: TextAlign.center,
          style: AppTypography.bodySecondary.copyWith(color: white),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: _openPrivacyPolicy,
          child: Text('PRIVACY POLICY', style: pixel(10, cyan)),
        ),
      ]),
    ),
  );

  Widget _score(AnalysisResponse data) {
    final score = data.healthScore;
    final color = score == null ? white : score >= 75 ? lime : score >= 60 ? yellow : score >= 40 ? const Color(0xffffa35c) : red;
    return _panel('HEALTH SCORE', Column(children: [
      Row(children: [
        Expanded(child: Text(score == null ? 'N/A' : '$score /100', style: pixel(18, color))),
        Expanded(child: Text(data.rating.toUpperCase(), textAlign: TextAlign.end, style: pixel(10, color))),
      ]),
      if (score != null) ...[
        const SizedBox(height: 12),
        LinearProgressIndicator(value: (score / 100).clamp(0.0, 1.0).toDouble(), color: color, backgroundColor: const Color(0xff193344), minHeight: 9),
      ],
    ]), color: color);
  }

  Widget _panel(String title, Widget child, {Color color = cyan}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: PixelPanel(
      border: const Color(0xff468293),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: pixel(10, color)),
          const SizedBox(height: 9),
          DefaultTextStyle(style: AppTypography.body, child: child),
        ]),
      ),
    ),
  );

  Widget _list(String title, List<String> items, Color color) => _panel(
    title,
    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final item in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('›', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Expanded(child: Text(item)),
          ]),
        ),
    ]),
    color: color,
  );
}

class _DashedTile extends CustomPainter {
  const _DashedTile();
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(2), const Radius.circular(10)));
    final paint = Paint()
      ..color = ScannerConsole.lime
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final metric in path.computeMetrics()) {
      for (double start = 0; start < metric.length; start += 12) {
        canvas.drawPath(metric.extractPath(start, (start + 7).clamp(0.0, metric.length).toDouble()), paint);
      }
    }
  }
  @override
  bool shouldRepaint(covariant _DashedTile oldDelegate) => false;
}

class _ScanAnimation extends StatefulWidget {
  const _ScanAnimation({required this.image});
  final File image;
  @override
  State<_ScanAnimation> createState() => _ScanAnimationState();
}

class _ScanAnimationState extends State<_ScanAnimation> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
  }
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedBuilder(
      animation: _controller,
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Image.file(widget.image, fit: BoxFit.contain),
      ),
      builder: (context, child) => CustomPaint(
        foregroundPainter: _ScanEffect(_controller.value),
        child: SizedBox.expand(child: child),
      ),
    ),
  );
}

/// An indeterminate scanner effect, never a fabricated percentage.
class _ScanEffect extends CustomPainter {
  const _ScanEffect(this.phase);
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w < 16 || h < 16) return;
    final lime = ScannerConsole.lime;
    final orbit = Rect.fromCenter(
      center: Offset(w / 2, h / 2),
      width: w * .88,
      height: h * .48,
    );
    canvas.drawOval(
      orbit,
      Paint()
        ..color = lime.withValues(alpha: .18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );
    canvas.drawArc(
      orbit, phase * 6.2831853, 3.5, false,
      Paint()
        ..color = lime.withValues(alpha: .72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final beamY = h * (.14 + .72 * phase);
    canvas.drawRect(
      Rect.fromLTWH(4, beamY - 5, w - 8, 10),
      Paint()..color = lime.withValues(alpha: .12),
    );
    canvas.drawLine(Offset(4, beamY), Offset(w - 4, beamY),
      Paint()..color = lime..strokeWidth = 3);
    final corner = (size.shortestSide * .10).clamp(8.0, 26.0).toDouble();
    final brackets = Paint()..color = lime..strokeWidth = 5..style = PaintingStyle.stroke;
    for (final x in [9.0, w - 9]) {
      for (final y in [9.0, h - 9]) {
        final dx = x < w / 2 ? corner : -corner;
        final dy = y < h / 2 ? corner : -corner;
        canvas.drawPath(Path()..moveTo(x + dx, y)..lineTo(x, y)..lineTo(x, y + dy), brackets);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ScanEffect oldDelegate) => oldDelegate.phase != phase;
}
