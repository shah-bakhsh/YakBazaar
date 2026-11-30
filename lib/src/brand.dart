import 'package:flutter/material.dart';

class Palette {
  static const orange = Color(0xFFF36B37);
  static const red = Color(0xFFD94440);
  static const ink = Color(0xFF1D2433);
  static const muted = Color(0xFF738094);
  static const paper = Color(0xFFFFFAF6);
  static const border = Color(0xFFE8E6E1);
  static const green = Color(0xFF147B52);
}

ThemeData yakTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.orange,
    primary: const Color(0xFFB83A15),
    secondary: Palette.red,
    surface: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.paper,
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      backgroundColor: Palette.paper,
      foregroundColor: Palette.ink,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Palette.border),
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Palette.ink,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Palette.border),
        borderRadius: BorderRadius.circular(20),
      ),
    ),
  );
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 50});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Palette.orange, Palette.red]),
        borderRadius: BorderRadius.circular(size * 0.31),
      ),
      child: CustomPaint(painter: _BazaarMarkPainter()),
    );
  }
}

class _BazaarMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .07
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width;
    final h = size.height;
    final roof = Path()
      ..moveTo(w * .22, h * .40)
      ..lineTo(w * .50, h * .19)
      ..lineTo(w * .78, h * .40);
    canvas.drawPath(roof, p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * .27, h * .42, w * .46, h * .36),
        Radius.circular(w * .055),
      ),
      p,
    );
    canvas.drawLine(Offset(w * .49, h * .59), Offset(w * .49, h * .78), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Expanded(child: Text(title, style: const TextStyle(
            color: Palette.ink, fontWeight: FontWeight.w800, fontSize: 19,
          ))),
          if (trailing != null) trailing!,
        ]),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.message,
    this.icon = Icons.inventory_2_outlined, this.action});
  final String title;
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 50, color: Palette.orange),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontSize: 20,
                fontWeight: FontWeight.w800, color: Palette.ink),
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center,
              style: const TextStyle(color: Palette.muted)),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      );
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

String formatMoney(num amount) =>
    'Rs ${amount.toStringAsFixed(2)}';

double asMoney(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

int asCount(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
