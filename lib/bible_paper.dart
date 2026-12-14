import 'package:flutter/material.dart';

class BiblePaper extends CustomPainter {
  const BiblePaper({this.variant = 0, this.dark = false, this.ornate = false});
  final bool dark;
  final bool ornate;
  final int variant;
  static const paperTones = [
    Color(0xfff3dfb8), Color(0xffeadcba), Color(0xffefd3b8), Color(0xffe9d5b0),
    Color(0xfff1d5ad), Color(0xffe7ddbb), Color(0xffefdbbf),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..shader = RadialGradient(
      center: Alignment(0.16, -0.12),
      radius: 0.98,
      colors: dark
          ? const [Color(0xff30251d), Color(0xff292018), Color(0xff1b140f)]
          : [const Color(0xfffff7e4), paperTones[variant],
              ornate ? const Color(0xffb48a59) : const Color(0xffdfc195)],
      stops: [0, 0.70, 1],
    ).createShader(bounds));

    final fleck = Paint()..color = dark ? const Color(0x1ee5bb83) : const Color(0x17794d24);
    // A fixed grain keeps the printed texture identical in the preview and PNG.
    var seed = 741 + 251 * variant;
    double fraction() {
      seed = (1664525 * seed + 1013904223) & 0xffffffff;
      return seed / 4294967296;
    }

    for (var i = 0; i < (ornate ? 6000 : 2400); i++) {
      final point = Offset(fraction() * size.width, fraction() * size.height);
      canvas.drawCircle(point, 0.12 + fraction() * 0.36, fleck);
    }
    final binding = Rect.fromLTWH(0, 0, ornate ? 33 : 18, size.height);
    canvas.drawRect(binding, Paint()..shader = const LinearGradient(
      colors: [Color(0xff523218), Color(0x9b754822), Color(0x1687653e), Color(0x0087653e)],
      stops: [0, 0.24, 0.65, 1],
    ).createShader(binding));
    if (!ornate || size.width < 28 || size.height < 20) return;
    final edge = Paint()
      ..color = const Color(0x70704b2b)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(15, 9, size.width - 10, size.height - 9),
        const Radius.circular(5),
      ),
      edge,
    );
  }

  @override
  bool shouldRepaint(BiblePaper oldDelegate) => oldDelegate.variant != variant || oldDelegate.dark != dark || oldDelegate.ornate != ornate;
}
