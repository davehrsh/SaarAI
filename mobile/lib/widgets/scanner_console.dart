import 'package:flutter/material.dart';

import '../core/theme/app_typography.dart';

/// One responsive arcade shell. Only its live content changes between states.
class ScannerConsole extends StatelessWidget {
  const ScannerConsole({
    super.key,
    required this.display,
    this.action,
  });

  final Widget display;
  final Widget? action;
  static const ink = Color(0xff041c28);
  static const lime = Color(0xffd2ff0a);
  static const cyan = Color(0xff62d5e9);
  static const cream = Color(0xfff9ded0);
  static const pink = Color(0xffdfb4b5);
  static const purple = Color(0xff5c456b);

  static TextStyle arcade(double size, Color color) =>
      AppTypography.arcade(fontSize: size, color: color).copyWith(height: 1.4);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, bounds) {
      final unit = (bounds.maxWidth / 390).clamp(.7, 1.4).toDouble();
      return CustomPaint(
        painter: _ShellPainter(unit),
        child: Padding(
          padding: EdgeInsets.all(12 * unit),
          child: Column(
            children: [
              SizedBox(
                height: 56 * unit,
                child: Row(
                  children: [
                    Expanded(child: _Vent(unit: unit)),
                    SizedBox(width: 5 * unit),
                    Flexible(
                      flex: 3,
                      child: PixelPanel(
                        fill: ink,
                        border: cream,
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 10 * unit, horizontal: 8),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('SAARAI', style: arcade(23 * unit, lime)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 5 * unit),
                    Expanded(child: _Vent(unit: unit)),
                  ],
                ),
              ),
              SizedBox(height: 4 * unit),
              Expanded(
                child: PixelPanel(
                  fill: const Color(0xff050b17),
                  border: purple,
                  stroke: 5 * unit,
                  child: Padding(
                    padding: EdgeInsets.all(9 * unit),
                    child: PixelPanel(
                      fill: ink,
                      border: const Color(0xff39798f),
                      stroke: 2 * unit,
                      child: Padding(
                        padding: EdgeInsets.all(3 * unit),
                        child: display,
                      ),
                    ),
                  ),
                ),
              ),
              if (action != null) ...[
                SizedBox(height: 8 * unit),
                action!,
              ],
            ],
          ),
        ),
      );
    });
  }
}

class _Vent extends StatelessWidget {
  const _Vent({required this.unit});
  final double unit;
  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      height: 7 * unit,
      color: const Color(0xff30243e),
      child: Center(
        child: Container(width: 20 * unit, height: 5 * unit, color: ScannerConsole.lime),
      ),
    ),
  );
}

/// Stepped edges are drawn at the actual layout size, never stretched screenshots.
Path _pixelPath(Rect r, double cut) {
  final s = cut.clamp(0.0, r.shortestSide / 4).toDouble();
  final p = s / 3;
  return Path()
    ..moveTo(r.left + s, r.top)
    ..lineTo(r.right - s, r.top)
    ..lineTo(r.right - s, r.top + p)
    ..lineTo(r.right - 2 * p, r.top + p)
    ..lineTo(r.right - 2 * p, r.top + 2 * p)
    ..lineTo(r.right - p, r.top + 2 * p)
    ..lineTo(r.right - p, r.top + s)
    ..lineTo(r.right, r.top + s)
    ..lineTo(r.right, r.bottom - s)
    ..lineTo(r.right - p, r.bottom - s)
    ..lineTo(r.right - p, r.bottom - 2 * p)
    ..lineTo(r.right - 2 * p, r.bottom - 2 * p)
    ..lineTo(r.right - 2 * p, r.bottom - p)
    ..lineTo(r.right - s, r.bottom - p)
    ..lineTo(r.right - s, r.bottom)
    ..lineTo(r.left + s, r.bottom)
    ..lineTo(r.left + s, r.bottom - p)
    ..lineTo(r.left + 2 * p, r.bottom - p)
    ..lineTo(r.left + 2 * p, r.bottom - 2 * p)
    ..lineTo(r.left + p, r.bottom - 2 * p)
    ..lineTo(r.left + p, r.bottom - s)
    ..lineTo(r.left, r.bottom - s)
    ..lineTo(r.left, r.top + s)
    ..lineTo(r.left + p, r.top + s)
    ..lineTo(r.left + p, r.top + 2 * p)
    ..lineTo(r.left + 2 * p, r.top + 2 * p)
    ..lineTo(r.left + 2 * p, r.top + p)
    ..lineTo(r.left + s, r.top + p)
    ..close();
}

class _ShellPainter extends CustomPainter {
  const _ShellPainter(this.unit);
  final double unit;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    void layer(double inset, Color color) {
      final rect = r.deflate(inset * unit);
      if (rect.width > 0 && rect.height > 0) {
        canvas.drawPath(_pixelPath(rect, 19 * unit), Paint()..color = color);
      }
    }
    layer(0, const Color(0xff21182f));
    layer(2, const Color(0xff856986));
    layer(5, ScannerConsole.cream);
    layer(8, ScannerConsole.pink);
    for (final x in [size.width * .22, size.width * .78]) {
      final light = Rect.fromCenter(center: Offset(x, 5 * unit), width: 36 * unit, height: 10 * unit);
      canvas.drawPath(_pixelPath(light, 3 * unit), Paint()..color = const Color(0xff292332));
      canvas.drawPath(_pixelPath(light.deflate(2 * unit), 2 * unit), Paint()..color = ScannerConsole.lime);
    }
    for (final x in [4 * unit, size.width - 4 * unit]) {
      final light = Rect.fromCenter(center: Offset(x, size.height * .22), width: 8 * unit, height: 48 * unit);
      canvas.drawPath(_pixelPath(light, 3 * unit), Paint()..color = const Color(0xff292332));
      canvas.drawPath(_pixelPath(light.deflate(2 * unit), 2 * unit), Paint()..color = ScannerConsole.lime);
    }
  }
  @override
  bool shouldRepaint(covariant _ShellPainter oldDelegate) => oldDelegate.unit != unit;
}

class PixelPanel extends StatelessWidget {
  const PixelPanel({super.key, required this.child, this.fill = ScannerConsole.ink,
    this.border = ScannerConsole.cyan, this.stroke = 2});
  final Widget child;
  final Color fill;
  final Color border;
  final double stroke;
  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: const _PixelClipper(),
    child: CustomPaint(
      painter: _PanelPainter(fill, border, stroke),
      child: Padding(padding: EdgeInsets.all(stroke), child: child),
    ),
  );
}

class _PixelClipper extends CustomClipper<Path> {
  const _PixelClipper();
  @override
  Path getClip(Size size) => _pixelPath(Offset.zero & size, 12);
  @override
  bool shouldReclip(covariant _PixelClipper oldClipper) => false;
}

class _PanelPainter extends CustomPainter {
  const _PanelPainter(this.fill, this.border, this.stroke);
  final Color fill, border;
  final double stroke;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawPath(_pixelPath(rect, 12), Paint()..color = border);
    if (rect.width > stroke * 2 && rect.height > stroke * 2) {
      canvas.drawPath(_pixelPath(rect.deflate(stroke), 10), Paint()..color = fill);
    }
  }
  @override
  bool shouldRepaint(covariant _PanelPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.border != border || oldDelegate.stroke != stroke;
}

class ConsoleAction extends StatelessWidget {
  const ConsoleAction({super.key, required this.label, required this.icon, required this.onPressed});
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => PixelPanel(
    fill: ScannerConsole.lime, border: const Color(0xff21182f), stroke: 4,
    child: Material(
      color: ScannerConsole.lime,
      child: InkWell(
        onTap: onPressed,
        child: Semantics(
          button: true,
          child: SizedBox(
            height: 58,
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, color: ScannerConsole.ink, size: 30),
                  const SizedBox(width: 12),
                  Container(width: 2, height: 27, color: ScannerConsole.ink),
                  const SizedBox(width: 12),
                  Text(label, style: ScannerConsole.arcade(17, ScannerConsole.ink)),
                ]),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Render only decorative artwork from the previously approved asset.
/// All text, frames, images, and controls remain real responsive widgets.
class ConsoleSprite extends StatelessWidget {
  const ConsoleSprite({super.key, required this.source, this.fit = BoxFit.contain});
  final Rect source;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: fit,
    child: SizedBox(
      width: source.width,
      height: source.height,
      child: ClipRect(
        child: Stack(children: [
          Positioned(
            left: -source.left,
            top: -source.top,
            width: 979,
            height: 600,
            child: Image.asset('assets/console/approved_console.png',
              fit: BoxFit.fill, filterQuality: FilterQuality.none, excludeFromSemantics: true),
          ),
        ]),
      ),
    ),
  );
}
