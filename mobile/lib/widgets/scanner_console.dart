import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme/app_typography.dart';
import '../models/analysis_response.dart';

/// Preserves the approved artwork; all controls and result values are live.
class ScannerConsole extends StatelessWidget {
  const ScannerConsole({
    super.key,
    this.result,
    required this.onPrimary,
    required this.pickerOpen,
    required this.onDismissPicker,
    required this.onCamera,
    required this.onGallery,
  });

  final AnalysisResponse? result;
  final VoidCallback onPrimary;
  final bool pickerOpen;
  final VoidCallback onDismissPicker;
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  static const _lime = Color(0xffd2ff0a);
  static const _ink = Color(0xff041c28);

  @override
  Widget build(BuildContext context) {
    final data = result;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 392),
        child: AspectRatio(
          aspectRatio: 300 / 492,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = constraints.maxWidth / 300;
              return ClipRRect(
                borderRadius: BorderRadius.circular(12 * scale),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      left: -(data == null ? 20 : 655) * scale,
                      top: -77 * scale,
                      width: 979 * scale,
                      height: 600 * scale,
                      child: Image.asset(
                        'assets/console/approved_console.png',
                        fit: BoxFit.fill,
                        filterQuality: FilterQuality.none,
                        excludeFromSemantics: true,
                      ),
                    ),
                    if (data != null)
                      // Conceal all example values, including while text wraps.
                      Positioned(
                        left: 49 * scale,
                        top: 143 * scale,
                        width: 201 * scale,
                        height: 212 * scale,
                        child: ColoredBox(
                          color: _ink,
                          child: _LiveScore(data: data, scale: scale),
                        ),
                      ),
                    if (!pickerOpen)
                      Positioned(
                        left: 35 * scale,
                        right: 28 * scale,
                        top: 401 * scale,
                        height: 56 * scale,
                        child: Semantics(
                          button: true,
                          label: data == null ? 'Add images' : 'Scan another',
                          child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              onTap: onPrimary,
                              borderRadius: BorderRadius.circular(16 * scale),
                            ),
                          ),
                        ),
                      ),
                    if (pickerOpen) ...[
                      Positioned.fill(
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5),
                          child: ModalBarrier(
                            color: const Color(0x61040811),
                            dismissible: true,
                            onDismiss: onDismissPicker,
                            semanticsLabel: 'Close photo picker',
                          ),
                        ),
                      ),
                      Positioned(
                        left: 36 * scale,
                        right: 36 * scale,
                        bottom: 24 * scale,
                        child: _PhotoPicker(
                          onClose: onDismissPicker,
                          onCamera: onCamera,
                          onGallery: onGallery,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  static TextStyle arcade(double size, Color color) =>
      AppTypography.arcade(fontSize: size, color: color).copyWith(height: 1.35);
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.onClose,
    required this.onCamera,
    required this.onGallery,
  });

  final VoidCallback onClose;
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Select input',
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xf2273142), Color(0xf20b1321)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: const Color(0xffb0a4b6)),
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0xb3000000),
              blurRadius: 22,
              offset: Offset(0, 9),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 6, 9, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const SizedBox(width: 36),
                  Expanded(
                    child: Text(
                      'SELECT INPUT',
                      style: ScannerConsole.arcade(11, ScannerConsole._lime),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    constraints: const BoxConstraints.tightFor(
                      width: 36,
                      height: 40,
                    ),
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.close, size: 17),
                    onPressed: onClose,
                    tooltip: 'Close photo picker',
                  ),
                ],
              ),
              const Text(
                'Capture or upload',
                style: TextStyle(
                  fontFamily: 'monospace',
                  color: Color(0xfff1e9f3),
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _PickerButton(
                      icon: Icons.camera_alt_outlined,
                      text: 'Camera',
                      onPressed: onCamera,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _PickerButton(
                      icon: Icons.photo_library_outlined,
                      text: 'Gallery',
                      onPressed: onGallery,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.icon,
    required this.text,
    required this.onPressed,
  });
  final IconData icon;
  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        minimumSize: const Size(0, 48),
        backgroundColor: ScannerConsole._lime,
        foregroundColor: const Color(0xff18101c),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: Color(0xff1b102a), width: 2),
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15),
            const SizedBox(width: 4),
            Text(
              text,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveScore extends StatelessWidget {
  const _LiveScore({required this.data, required this.scale});

  final AnalysisResponse data;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final score = data.healthScore;
    final color = switch (score) {
      null => const Color(0xff9daec0),
      >= 70 => ScannerConsole._lime,
      >= 50 => const Color(0xffffd277),
      _ => const Color(0xffff8a43),
    };
    return SingleChildScrollView(
      primary: false,
      padding: EdgeInsets.fromLTRB(2 * scale, 1, 2 * scale, 3 * scale),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _box(
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    data.productName?.trim().isNotEmpty == true
                        ? data.productName!
                        : 'Unknown product',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                SizedBox(width: 5 * scale),
                Expanded(
                  flex: 2,
                  child: Text(
                    data.brand?.trim().isNotEmpty == true
                        ? data.brand!
                        : 'Unknown brand',
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 5 * scale),
          _box(
            Row(
              children: [
                Text(
                  score == null ? '—' : '$score',
                  style: ScannerConsole.arcade(17 * scale, color),
                ),
                if (score != null)
                  Text(' /100', style: ScannerConsole.arcade(7 * scale, color)),
                SizedBox(width: 5 * scale),
                Expanded(
                  child: Text(
                    data.rating.isEmpty ? 'UNRATED' : data.rating.toUpperCase(),
                    textAlign: TextAlign.end,
                    style: ScannerConsole.arcade(7 * scale, color),
                  ),
                ),
              ],
            ),
          ),
          if (score != null) ...[
            SizedBox(height: 5 * scale),
            _box(
              LinearProgressIndicator(
                value: (score / 100).clamp(0.0, 1.0).toDouble(),
                color: color,
                backgroundColor: const Color(0xff193344),
                minHeight: 6 * scale,
                semanticsLabel: 'Health score',
                semanticsValue: '$score out of 100',
              ),
            ),
          ],
          SizedBox(height: 6 * scale),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _factors(
                  'POSITIVE\nFACTORS',
                  data.positiveFactors,
                  ScannerConsole._lime,
                ),
              ),
              SizedBox(width: 6 * scale),
              Expanded(
                child: _factors(
                  'NEGATIVE\nFACTORS',
                  data.negativeFactors,
                  const Color(0xffff7070),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _box(Widget child) => Container(
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xffa1b6cc)),
      borderRadius: BorderRadius.circular(6 * scale),
    ),
    padding: EdgeInsets.all(4 * scale),
    child: DefaultTextStyle(
      style: TextStyle(
        fontSize: 9 * scale,
        color: const Color(0xfff6efff),
        height: 1.2,
      ),
      child: child,
    ),
  );

  Widget _factors(String title, List<String> values, Color color) => _box(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: ScannerConsole.arcade(6.8 * scale, color)),
        if (values.isEmpty) const Text('None reported'),
        for (final factor in values)
          Padding(
            padding: EdgeInsets.only(top: 4 * scale),
            child: Text('› $factor'),
          ),
      ],
    ),
  );
}
