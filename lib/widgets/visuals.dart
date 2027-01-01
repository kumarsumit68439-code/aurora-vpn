import 'dart:math';
import 'package:flutter/material.dart';

class Radar extends StatefulWidget {
  final Color color;
  const Radar(this.color, {super.key});
  @override
  State<Radar> createState() => _RadarState();
}
class _RadarState extends State<Radar> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  @override
  void dispose() { c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: widget.color), duration: const Duration(milliseconds: 700),
      builder: (_, color, __) => AnimatedBuilder(animation: c,
          builder: (_, __) => CustomPaint(size: const Size.square(220), painter: _Pulse(c.value, color!))));
}
class _Pulse extends CustomPainter {
  final double t; final Color color;
  _Pulse(this.t, this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final o = s.center(Offset.zero), r = s.width / 2;
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      canvas.drawCircle(o, r * p, Paint()..style = PaintingStyle.stroke..strokeWidth = 2
        ..color = color.withOpacity(1 - p));
    }
    canvas.drawArc(Rect.fromCircle(center: o, radius: r), t * 2 * pi, 1, true,
        Paint()..color = color.withOpacity(.18));
    canvas.drawCircle(o, 14, Paint()..color = color);
  }
  @override
  bool shouldRepaint(_Pulse old) => true;
}

class Graph extends CustomPainter {
  final List<double> down, up;
  Graph(this.down, this.up);
  @override
  void paint(Canvas canvas, Size s) {
    final top = [1024.0, ...down, ...up].reduce(max);
    void line(List<double> v, Color c) {
      final path = Path();
      for (var i = 0; i < v.length; i++) {
        final x = s.width * i / 39, y = s.height * (1 - v[i] / top);
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(path, Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = 2);
    }
    line(down, const Color(0xFF2CFFCC));
    line(up, const Color(0xFF8A6EFF));
  }
  @override
  bool shouldRepaint(Graph old) => true;
}
