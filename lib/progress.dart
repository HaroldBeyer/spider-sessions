import 'package:flutter/material.dart';
import 'board.dart';

class TableProgress extends StatelessWidget {
  final int theme, runs, goal, rounds, capacity;
  final Color accent;
  final VoidCallback? deal;
  final bool compact;
  const TableProgress(
      {super.key,
      required this.theme,
      required this.runs,
      required this.goal,
      required this.rounds,
      required this.capacity,
      required this.accent,
      required this.deal,
      required this.compact});

  @override
  Widget build(BuildContext context) {
    Widget pile(bool stock) {
      final total = stock ? capacity : goal;
      final count = stock ? rounds : runs;
      final label = stock ? 'Rodadas' : 'Sequências';
      final caption = Text('$label  $count/$total',
          style: TextStyle(
              color: stock ? accent : Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700));
      final cards = Row(mainAxisSize: MainAxisSize.min, children: [
        for (int i = 0; i < total; i++)
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: CustomPaint(
                      key: ValueKey(i < count),
                      size: Size(stock ? 24 : 20, 30),
                      painter: _PileCard(theme, accent, stock, i < count))))
      ]);
      return Expanded(
          flex: stock ? 44 : 56,
          child: Semantics(
              label: stock
                  ? '$rounds de $capacity rodadas restantes. Distribuir cartas'
                  : '$runs de $goal sequências completas',
              button: stock,
              enabled: !stock || deal != null,
              child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: stock ? deal : null,
                  child: ExcludeSemantics(
                      child: Container(
                          height: compact ? 38 : 65,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 3),
                          decoration: BoxDecoration(
                              color: stock
                                  ? accent.withOpacity(.10)
                                  : Colors.white.withOpacity(.045),
                              borderRadius: BorderRadius.circular(12)),
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: compact
                                  ? Row(children: [
                                      caption,
                                      const SizedBox(width: 8),
                                      cards
                                    ])
                                  : Column(children: [
                                      caption,
                                      const SizedBox(height: 5),
                                      cards
                                    ])))))));
    }

    return Row(children: [pile(false), const SizedBox(width: 6), pile(true)]);
  }
}

class _PileCard extends CustomPainter {
  final int theme;
  final Color accent;
  final bool stock, filled;
  _PileCard(this.theme, this.accent, this.stock, this.filled);
  @override
  bool shouldRepaint(_PileCard oldDelegate) =>
      oldDelegate.theme != theme ||
      oldDelegate.filled != filled ||
      oldDelegate.stock != stock;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(1, 1, size.width - 2, size.height - 5);
    final front = RRect.fromRectAndRadius(rect, const Radius.circular(3));
    final paint = Paint();
    if (!filled) {
      canvas.drawRRect(
          front,
          paint
            ..style = PaintingStyle.stroke
            ..color = Colors.white30);
      canvas.drawLine(rect.center - const Offset(3, 0),
          rect.center + const Offset(3, 0), paint);
      return;
    }
    for (final offset in [4.0, 2.0, 0.0]) {
      final shape = front.shift(Offset(0, offset));
      canvas.drawRRect(
          shape,
          paint
            ..style = PaintingStyle.fill
            ..color = stock ? const Color(0xff171120) : Colors.white);
      canvas.drawRRect(
          shape,
          paint
            ..style = PaintingStyle.stroke
            ..color = stock ? accent : Colors.black54);
    }
    if (stock) {
      cover(canvas, Rect.fromCenter(center: rect.center, width: 19, height: 19),
          theme);
    } else {
      final text = TextPainter(
          text: TextSpan(
              text: 'K',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Color(shades[theme]))),
          textDirection: TextDirection.ltr)
        ..layout();
      text.paint(
          canvas, rect.center - Offset(text.width / 2, text.height / 2 + 2));
      text.dispose();
      canvas.drawLine(
          rect.bottomLeft + const Offset(4, -4),
          rect.bottomRight - const Offset(4, 4),
          paint
            ..color = Color(shades[theme])
            ..strokeWidth = 2);
    }
  }
}
