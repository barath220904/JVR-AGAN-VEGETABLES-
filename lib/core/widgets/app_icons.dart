import 'package:material_ui/material_ui.dart';
import 'package:path_drawing/path_drawing.dart';

/// SVG path data (24x24 viewBox, 1.9 stroke) copied from the design's Icon component.
abstract final class AppIcons {
  static const home = 'M3 11l9-8 9 8M5 10v10h5v-6h4v6h5V10';
  static const orders =
      'M9 3h6a1 1 0 011 1v1H8V4a1 1 0 011-1zM8 5H6a1 1 0 00-1 1v14a1 1 0 001 1h12a1 1 0 001-1V6a1 1 0 00-1-1h-2M9 12h6M9 16h4';
  static const wallet = 'M20 7H5a2 2 0 010-4h13v4zM3 5v14a2 2 0 002 2h15V7M16 14h2';
  static const grid = 'M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z';
  static const tasks = 'M9 11l3 3 8-8M20 12v7a2 2 0 01-2 2H6a2 2 0 01-2-2V5a2 2 0 012-2h11';
  static const bell = 'M6 8a6 6 0 0112 0c0 7 3 9 3 9H3s3-2 3-9M10 21a2 2 0 004 0';
  static const user = 'M20 21v-2a4 4 0 00-4-4H8a4 4 0 00-4 4v2M12 11a4 4 0 100-8 4 4 0 000 8z';
  static const users =
      'M17 21v-2a4 4 0 00-4-4H5a4 4 0 00-4 4v2M9 11a4 4 0 100-8 4 4 0 000 8zM23 21v-2a4 4 0 00-3-3.87M16 3.13a4 4 0 010 7.75';
  static const userPlus =
      'M16 21v-2a4 4 0 00-4-4H5a4 4 0 00-4 4v2M8.5 11a4 4 0 100-8 4 4 0 000 8zM20 8v6M23 11h-6';
  static const plus = 'M12 5v14M5 12h14';
  static const search = 'M11 19a8 8 0 100-16 8 8 0 000 16zM21 21l-4.3-4.3';
  static const back = 'M15 18l-6-6 6-6';
  static const right = 'M9 18l6-6-6-6';
  static const down = 'M6 9l6 6 6-6';
  static const check = 'M20 6L9 17l-5-5';
  static const x = 'M18 6L6 18M6 6l12 12';
  static const calendar = 'M8 2v4M16 2v4M3 10h18M5 4h14a2 2 0 012 2v14a2 2 0 01-2 2H5a2 2 0 01-2-2V6a2 2 0 012-2z';
  static const clock = 'M12 21a9 9 0 100-18 9 9 0 000 18zM12 7v5l3 2';
  static const phone =
      'M22 16.9v3a2 2 0 01-2.2 2 19.8 19.8 0 01-8.6-3.1 19.5 19.5 0 01-6-6A19.8 19.8 0 012.1 4.2 2 2 0 014.1 2h3a2 2 0 012 1.7c.1 1 .4 1.9.7 2.8a2 2 0 01-.5 2.1L8 9.9a16 16 0 006 6l1.3-1.3a2 2 0 012.1-.4c.9.3 1.8.6 2.8.7a2 2 0 011.7 2z';
  static const pin = 'M21 10c0 7-9 13-9 13S3 17 3 10a9 9 0 0118 0zM12 13a3 3 0 100-6 3 3 0 000 6z';
  static const rupee = 'M6 3h12M6 8h12M6 13l8.5 8M6 13h3M9 13c6.667 0 6.667-10 0-10';
  static const up = 'M23 6l-9.5 9.5-5-5L1 18M17 6h6v6';
  static const inn = 'M17 7L7 17M17 17H7V7';
  static const out = 'M7 17L17 7M7 7h10v10';
  static const sliders = 'M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3M1 14h6M9 8h6M17 16h6';
  static const shield = 'M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z';
  static const lock = 'M5 11h14a1 1 0 011 1v8a1 1 0 01-1 1H5a1 1 0 01-1-1v-8a1 1 0 011-1zM8 11V7a4 4 0 018 0v4';
  static const logout = 'M9 21H5a2 2 0 01-2-2V5a2 2 0 012-2h4M16 17l5-5-5-5M21 12H9';
  static const cloud = 'M18 10h-1.3A8 8 0 109 20h9a5 5 0 000-10z';
  static const truck =
      'M1 3h15v13H1zM16 8h4l3 3v5h-7zM5.5 21a2.5 2.5 0 100-5 2.5 2.5 0 000 5zM18.5 21a2.5 2.5 0 100-5 2.5 2.5 0 000 5z';
  static const box = 'M21 8l-9-5-9 5v8l9 5 9-5V8zM3.3 7L12 12l8.7-5M12 22V12';
  static const receipt = 'M5 3h14v18l-3-2-2 2-2-2-2 2-2-2-3 2V3zM9 8h6M9 12h6';
  static const filter = 'M3 5h18l-7 8v6l-4 2v-8L3 5z';
  static const edit = 'M12 20h9M16.5 3.5a2.1 2.1 0 013 3L7 19l-4 1 1-4L16.5 3.5z';
  static const trash = 'M3 6h18M8 6V4h8v2M19 6l-1 14H6L5 6';
  static const alert = 'M12 21a9 9 0 100-18 9 9 0 000 18zM12 8v4M12 16h.01';
  static const store = 'M3 9l1-5h16l1 5M3 9a3 3 0 006 0 3 3 0 006 0 3 3 0 006 0M5 12v9h14v-9';
  static const leaf =
      'M11 20A7 7 0 019.8 6.1C15.5 5 17 4.5 19 2c1 2 2 4.2 2 8 0 5.5-4.8 10-10 10zM2 21c0-3 1.9-5.7 4.8-7';
  static const download = 'M21 15v4a2 2 0 01-2 2H5a2 2 0 01-2-2v-4M7 10l5 5 5-5M12 15V3';
  static const eye = 'M1 12s4-8 11-8 11 8 11 8-4 8-11 8S1 12 1 12zM12 15a3 3 0 100-6 3 3 0 000 6z';
  static const cash = 'M2 6h20v12H2zM12 15a3 3 0 100-6 3 3 0 000 6z';
  static const book =
      'M4 19.5A2.5 2.5 0 016.5 17H20V2H6.5A2.5 2.5 0 004 4.5v15zM4 19.5A2.5 2.5 0 006.5 22H20v-5';
  static const activity = 'M22 12h-4l-3 9L9 3l-3 9H2';
  static const list = 'M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01';
}

/// Renders an [AppIcons] path natively with a [CustomPainter] (no SVG/WebView).
class AppIcon extends StatelessWidget {
  const AppIcon(this.path, {super.key, this.size = 22, this.color});

  final String path;
  final double size;
  final Color? color;

  /// Parsed paths are kept so each icon string is parsed only once.
  static final Map<String, Path> _cache = {};

  static Path _parsed(String d) => _cache.putIfAbsent(d, () => parseSvgPathData(d));

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? DefaultTextStyle.of(context).style.color ?? Colors.black;
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _IconPainter(_parsed(path), c),
      ),
    );
  }
}

/// Strokes the path, scaled from its 24x24 box to the requested size.
class _IconPainter extends CustomPainter {
  _IconPainter(this.path, this.color);
  final Path path;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.color != color || old.path != path;
}
