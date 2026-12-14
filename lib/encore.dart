import 'dart:math';
import 'package:flutter/material.dart';

class Encore extends StatelessWidget {
  final Color color;
  final String stats;
  final VoidCallback close;
  final double delay;
  const Encore(
      {super.key,
      required this.color,
      required this.stats,
      required this.close,
      required this.delay});

  @override
  Widget build(BuildContext context) {
    final length = delay + 6;
    return TweenAnimationBuilder<double>(
        duration: Duration(milliseconds: (length * 1000).round()),
        curve: Curves.linear,
        tween: Tween(begin: 0, end: length),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.emoji_events_rounded, size: 86, color: color),
          const Text('Você venceu!',
              style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic)),
          Text(stats,
              style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          const SizedBox(height: 18),
          FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: color, foregroundColor: Colors.black),
              onPressed: close,
              icon: const Icon(Icons.album),
              label: const Text('Voltar aos álbuns'))
        ]),
        builder: (context, value, child) {
          final time = value - delay;
          if (time <= 0) return const SizedBox.shrink();
          final progress = (time / .8).clamp(0.0, 1.0);
          return ColoredBox(
              color: Colors.black.withOpacity(.77 * progress),
              child: CustomPaint(
                  painter: _Finale(time, color),
                  child: Center(
                      child: Opacity(
                          opacity: progress,
                          child: Transform.scale(
                              scale: Curves.easeOutBack.transform(progress),
                              child: FittedBox(
                                  fit: BoxFit.scaleDown, child: child))))));
        });
  }
}

class _Finale extends CustomPainter {
  final double t;
  final Color accent;
  _Finale(this.t, this.accent);
  @override
  bool shouldRepaint(_Finale oldDelegate) => oldDelegate.t != t;
  @override
  void paint(Canvas canvas, Size size) {
    final palette = [
      accent,
      Colors.amberAccent,
      Colors.white,
      Colors.cyanAccent,
      Colors.pinkAccent
    ];
    final rnd = Random(72);
    final brush = Paint();
    final w = size.width, h = size.height;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (int i = 0; i < 8; i++) {
      final x = i.isEven ? 0.16 : .84;
      final center = Offset(w * x, h * (.18 + (i % 3) * .26));
      final age = t - i * .61;
      if (age < 0 || age > 1.1) continue;
      final radius = min(w, h) * .3 * (1 - exp(-age * 3));
      for (int k = 0; k < 32; k++) {
        final angle = k * pi / 16 + i;
        final vector =
            Offset(cos(angle), sin(angle)) * (k.isEven ? radius : radius * .68);
        final pos = center + vector + Offset(0, age * age * 42);
        canvas.drawLine(
            pos - vector * (.22 * (1 - age / 1.1)),
            pos,
            brush
              ..strokeWidth = 2.6
              ..color = palette[(i + k) % 5].withOpacity(1 - age / 1.1));
      }
    }
    for (int i = 0; i < 190; i++) {
      final age = t - rnd.nextDouble() * 2.9;
      final speed = .8 + rnd.nextDouble() * .65;
      final x = rnd.nextDouble() * w;
      final angle = rnd.nextDouble() * pi;
      if (age < 0) continue;
      final y = h * (-.08 + age * speed * .29 + age * age * .07);
      if (y > h + 20) continue;
      canvas.save();
      canvas.translate(x + sin(age * 4 + angle * 7) * 24, y);
      canvas.rotate(angle + age * 4);
      canvas.scale(cos(angle + age * 7), 1);
      canvas.drawRect(
          const Rect.fromLTWH(-4, -7, 8, 14), brush..color = palette[i % 5]);
      canvas.restore();
    }
    canvas.restore();
  }
}
