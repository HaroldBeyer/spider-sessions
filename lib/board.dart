import 'dart:ui' as ui;
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'spider.dart';

late ui.Image atlas;
late ui.Image courtDark, courtLive;
const typefaces = [
  "GrenzeGotisch",
  "MetalMania",
  "MedievalSharp",
  "Orbitron",
  "Monoton",
  "Bungee",
  "NewRocker"
];
const shades = [
  0xff421764,
  0xff19202c,
  0xff124431,
  0xff074662,
  0xff651052,
  0xff58310a,
  0xff421127
];

void cover(Canvas c, Rect dest, int id) {
  final w = atlas.width / 3, h = atlas.height / 4;
  c.drawImageRect(
      atlas,
      Rect.fromLTWH(id % 3 * w, id ~/ 3 * h, w, h).deflate(3),
      dest,
      Paint()..filterQuality = FilterQuality.medium);
}

class Album extends CustomPainter {
  final int id;
  Album(this.id);
  @override
  void paint(Canvas canvas, Size size) => cover(canvas, Offset.zero & size, id);
  @override
  bool shouldRepaint(Album oldDelegate) => oldDelegate.id != id;
}

class TableGame extends FlameGame {
  final Spider s;
  final int theme;
  final Color accent;
  final VoidCallback changed;
  TableGame(this.s, this.theme, this.accent, this.changed);
  int from = -1, row = -1, target = -1;
  Offset? start, drag;
  int? pointer;
  double elapsed = 0;
  String action = 'opening';
  double get dealTime => action == 'opening'
      ? 0.94
      : action == 'deal'
          ? 0.78
          : 0;
  double get collectTime => s.completed.isEmpty ? 0 : .98;
  double get finishAt =>
      dealTime + collectTime + (s.revealed.isEmpty ? 0 : .32);
  void animate(String event) {
    action = event;
    elapsed = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    elapsed += min(dt, .065);
  }

  double unit(double x) => x.clamp(0.0, 1.0);
  void skip() {
    elapsed = max(elapsed, finishAt);
  }

  double get pitch => size.x / s.piles.length;
  double get w => pitch * .92;
  bool get portrait => size.y > size.x * .93 && size.x < 720;
  double get h => min(w * (portrait ? 2.45 : 1.55), size.y * .65);
  double get fold => min(w * .15, max(3.0, (size.y - h - 12) / 9));
  double step(int i) => min(
      max(portrait ? 29.0 : 19.0, w * .31),
      max(
          2.0,
          (size.y - h - 12 - s.hidden[i] * fold) /
              max(1, s.piles[i].length - s.hidden[i] - 1)));
  double y(int i, int j) =>
      6 + min(j, s.hidden[i]) * fold + max(0, j - s.hidden[i]) * step(i);
  (int, int, int)? preview;
  void reset() {
    preview = null;
    from = row = target = -1;
    drag = start = null;
  }

  void down(Offset p) {
    skip();
    start = null;
    target = -1;
    final i = (p.dx / pitch).floor();
    if (i < 0 || i >= s.piles.length) return;
    if (from >= 0 && i != from && s.move(from, row, i)) {
      reset();
      changed();
      return;
    }
    reset();
    for (int j = s.piles[i].length - 1; j >= 0; j--) {
      if (y(i, j) <= p.dy && p.dy <= y(i, j) + h) {
        if (s.movable(i, j)) {
          from = i;
          row = j;
          start = p;
        }
        break;
      }
    }
  }

  void move(Offset p) {
    if (start == null || from < 0 || !p.isFinite || pitch <= 0) return;
    if (drag != null || (p - start!).distance > 5) {
      final delta = p - start!;
      final left = from * pitch + pitch * .04;
      drag = Offset(
          delta.dx.clamp(-left, max(-left, size.x - w - left)), delta.dy);
      target = p.dx < 0 || p.dx >= size.x ? -1 : (p.dx / pitch).floor();
    }
  }

  void up() {
    if (drag != null) {
      final ok =
          target >= 0 && target < s.piles.length && s.move(from, row, target);
      reset();
      if (ok) changed();
    }
    start = null;
  }

  @override
  Color backgroundColor() => Colors.transparent;
  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final c = canvas;
    final brush = Paint();
    final radius = Radius.circular(w * .065);
    void card(int i, int j,
        {CardId? extra, bool faceDown = false, double? top}) {
      final p = s.piles[i];
      final rect = Rect.fromLTWH(i * pitch + pitch * .04, top ?? y(i, j), w, h);
      final shape = RRect.fromRectAndRadius(rect, radius);
      final src = preview?.$1 ?? from, destCol = preview?.$3 ?? target;
      final active = i == src && j >= (preview?.$2 ?? row) ||
          i == destCol && j == p.length - 1 ||
          i == destCol && p.isEmpty;
      final back = faceDown || (extra == null && j < s.hidden[i]);
      final empty = p.isEmpty && extra == null;
      c.drawRRect(
          shape.shift(const Offset(0, 2)), Paint()..color = Colors.black54);
      c.drawRRect(
          shape,
          brush
            ..color = empty
                ? accent.withOpacity(.12)
                : back
                    ? const Color(0xff191422)
                    : Color.lerp(Colors.white, accent, .085)!);
      if (!empty) {
        final v = extra ?? p[j];
        if (back) {
          cover(
              c,
              Rect.fromLTWH(rect.left + w * .04, rect.center.dy - w * .46,
                  w * .92, w * .92),
              theme);
        } else {
          final shade = Color(shades[theme]);
          c.drawRRect(
              shape,
              Paint()
                ..shader = LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(Colors.white, accent, .13)!,
                      Colors.white,
                      Color.lerp(Colors.white, accent, .38)!
                    ]).createShader(rect));
          final rank = [
            '',
            'A',
            '2',
            '3',
            '4',
            '5',
            '6',
            '7',
            '8',
            '9',
            '10',
            'J',
            'Q',
            'K'
          ][v.rank];
          final ink = [
            shade,
            const Color(0xffc01742),
            const Color(0xff006855),
            const Color(0xffab3900)
          ][v.suit];
          final label = TextPainter(
              text: TextSpan(
                  text: rank,
                  style: TextStyle(
                      color: ink,
                      fontSize:
                          min(w * .406, min(max(20.0, w * .24), step(i) * .89)),
                      height: 1,
                      fontWeight: FontWeight.w900)),
              textDirection: TextDirection.ltr)
            ..layout();
          void corner() {
            label.paint(c, rect.topLeft + Offset(w * .055, 1));
            final r = label.height * .43;
            c.save();
            c.translate(rect.left + w * .08 + label.width + r,
                rect.top + 1 + label.height * .56);
            c.scale(r);
            final pip = Path();
            if (v.suit == 3) {
              pip
                ..moveTo(0, -1)
                ..lineTo(.78, 0)
                ..lineTo(0, 1)
                ..lineTo(-.78, 0)
                ..close();
            } else if (v.suit == 2) {
              for (final o in [
                const Offset(0, -.52),
                const Offset(-.47, .12),
                const Offset(.47, .12)
              ]) {
                pip.addOval(Rect.fromCircle(center: o, radius: .48));
              }
            } else {
              if (v.suit == 1) c.scale(1, -1);
              pip
                ..moveTo(0, -1)
                ..cubicTo(.26, -.64, 1, -.28, .93, .24)
                ..cubicTo(.88, .7, .33, .79, 0, .4)
                ..cubicTo(-.33, .79, -.88, .7, -.93, .24)
                ..cubicTo(-1, -.28, -.26, -.64, 0, -1);
            }
            c.drawPath(pip, brush..color = ink);
            if (v.suit.isEven) {
              c.drawPath(
                  Path()
                    ..moveTo(0, 0)
                    ..lineTo(.37, 1)
                    ..lineTo(-.37, 1)
                    ..close(),
                  brush);
            }
            c.restore();
          }

          corner();
          if (portrait) {
            c.save();
            c.translate(rect.center.dx, rect.center.dy);
            c.rotate(pi);
            c.translate(-rect.center.dx, -rect.center.dy);
            corner();
            c.restore();
          }
          final area = Rect.fromLTRB(
              rect.left + w * .035,
              rect.top + label.height + 3,
              rect.right - w * .035,
              rect.bottom - (portrait ? label.height + 3 : w * .04));
          label.dispose();
          if (!area.isEmpty) {
            if (v.rank >= 11) {
              final sheet = theme < 4 ? courtDark : courtLive;
              final sw = sheet.width / 3,
                  sh = sheet.height / (theme < 4 ? 4 : 3);
              final source =
                  Rect.fromLTWH((v.rank - 11) * sw, (theme % 4) * sh, sw, sh)
                      .deflate(3);
              final side = min(area.width, area.height);
              final dest = Rect.fromCenter(
                  center: area.center, width: side, height: side);
              c.drawImageRect(sheet, source, dest,
                  Paint()..filterQuality = FilterQuality.medium);
            } else {
              final border = Paint()
                ..color = shade.withOpacity(.33)
                ..style = PaintingStyle.stroke
                ..strokeWidth = max(.7, w * .012);
              final frame = area.deflate(w * .05);
              if (!frame.isEmpty) {
                final radius = [.25, .01, .14, 0, .4, .32, .045][theme] * w;
                c.drawRRect(
                    RRect.fromRectAndRadius(frame, Radius.circular(radius)),
                    border);
                if (theme == 0 || theme == 2 || theme == 4) {
                  c.drawOval(frame.deflate(w * .03),
                      border..color = shade.withOpacity(.12));
                }
              }
              final glyph = TextPainter(
                  text: TextSpan(
                      text: rank,
                      style: TextStyle(
                          fontFamily: 'Deck${typefaces[theme]}',
                          fontSize: w * .75,
                          color: ink,
                          height: 1.16,
                          fontWeight: theme == 0 || theme == 3
                              ? FontWeight.w700
                              : FontWeight.normal)),
                  textDirection: TextDirection.ltr)
                ..layout();
              final scale = min(
                  1.0,
                  min(area.width * .77 / glyph.width,
                      area.height * .78 / glyph.height));
              c.save();
              c.translate(area.center.dx, area.center.dy);
              c.scale(scale);
              glyph.paint(c, Offset(-glyph.width / 2, -glyph.height / 2));
              c.restore();
              glyph.dispose();
            }
          }
        }
      }
      c.drawRRect(
          shape,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (active ? 3 : 1)
            ..color = active
                ? (i == destCol ? Colors.greenAccent : Colors.amberAccent)
                : back || empty
                    ? accent.withOpacity(.64)
                    : Colors.black38);
    }

    final flying = <VoidCallback>[];
    void flight(int i, int j, double top, double startTime, double duration,
        {CardId? extra}) {
      final t = unit((elapsed - startTime) / duration);
      if (t == 0) return;
      if (t == 1) {
        card(i, j, top: top, extra: extra);
        return;
      }
      flying.add(() {
        final end = Offset((i + .5) * pitch, top + h / 2);
        final pos = Offset.lerp(Offset(size.x * .82, size.y - h * .1), end,
            Curves.easeOutCubic.transform(t))!;
        c.save();
        c.translate(pos.dx, pos.dy - sin(pi * t) * size.y * .07);
        c.rotate((1 - t) * .26);
        c.scale(max(.025, cos(pi * t).abs()), 1);
        c.translate(-end.dx, -end.dy);
        card(i, j, top: top, faceDown: t < .5, extra: extra);
        c.restore();
      });
    }

    for (int i = 0; i < s.piles.length; i++) {
      final pile = s.piles[i];
      for (int j = 0; j < max(1, pile.length); j++) {
        if (drag != null && i == from && j >= row) continue;
        final top = y(i, j);
        if (elapsed < dealTime && action == 'opening') {
          flight(i, j, top, (j * s.piles.length + i) * .011, .32);
        } else if (elapsed < dealTime &&
            j == pile.length - 1 &&
            !s.completed.any((r) => r.$1 == i)) {
          flight(i, j, top, i * .05, .32);
        } else if (j == pile.length - 1 &&
            s.revealed.contains(i) &&
            elapsed < finishAt) {
          final t = unit((elapsed - dealTime - collectTime) / .32);
          final x = (i + .5) * pitch;
          c.save();
          c.translate(x, 0);
          c.scale(max(.02, cos(pi * t).abs()), 1);
          c.translate(-x, 0);
          card(i, j, faceDown: t < .5);
          c.restore();
        } else {
          card(i, j);
        }
      }
    }
    if (s.completed.isNotEmpty && elapsed < dealTime + collectTime) {
      final age = elapsed - dealTime;
      for (final run in s.completed) {
        final i = run.$1;
        final base =
            min(y(i, s.piles[i].length), max(6.0, size.y - h - 12 * step(i)));
        final gap = min(step(i), (size.y - base - h) / 12);
        for (int j = 0; j < 13; j++) {
          final top = base + gap * j;
          if (age < 0 && j == 12) {
            flight(i, j, top, i * .05, .32, extra: run.$2[j]);
            continue;
          }
          final t = unit((age - .035 * (12 - j)) / .52);
          if (t >= 1) continue;
          final p = Curves.easeInOut.transform(t);
          final origin = Offset((i + .5) * pitch, top + h / 2);
          final dest = Offset.lerp(origin, Offset(size.x * .88, -h * .15), p)!;
          c.save();
          c.translate(dest.dx, dest.dy - 60 * sin(pi * t));
          c.rotate(t * .5);
          c.scale(1 - p * .86);
          c.translate(-origin.dx, -origin.dy);
          card(i, j, extra: run.$2[j], top: top);
          c.restore();
        }
      }
      if (age > 0) {
        final label = TextPainter(
            text: TextSpan(
                text: 'Sequência completa!',
                style: TextStyle(
                    fontSize: min(32.0, size.x * .068),
                    fontWeight: FontWeight.w900,
                    color: accent,
                    shadows: const [Shadow(blurRadius: 10)])),
            textDirection: TextDirection.ltr)
          ..layout();
        final pos = Offset((size.x - label.width) / 2, size.y * .67 - age * 22);
        c.drawRRect(
            RRect.fromRectAndRadius(
                (pos & label.size).inflate(9), const Radius.circular(12)),
            Paint()..color = Colors.black87);
        label.paint(c, pos);
      }
    }
    for (final draw in flying) {
      draw();
    }
    if (drag != null && from >= 0) {
      c.save();
      c.translate(drag!.dx, drag!.dy);
      for (int j = row; j < s.piles[from].length; j++) {
        card(from, j);
      }
      c.restore();
    }
  }
}
