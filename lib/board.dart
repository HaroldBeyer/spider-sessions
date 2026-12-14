import 'dart:ui' as ui;
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'spider.dart';

late ui.Image atlas;
late ui.Image rock;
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
    if (start != null && (p - start!).distance > 5) {
      drag = p - start!;
      target = (p.dx / pitch).floor();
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
    void card(int i, int j) {
      final p = s.piles[i];
      final rect = Rect.fromLTWH(i * pitch + pitch * .04, y(i, j), w, h);
      final shape = RRect.fromRectAndRadius(rect, radius);
      final src = preview?.$1 ?? from, destCol = preview?.$3 ?? target;
      final active = i == src && j >= (preview?.$2 ?? row) ||
          i == destCol && j == p.length - 1 ||
          i == destCol && p.isEmpty;
      final back = j < s.hidden[i];
      c.drawRRect(
          shape.shift(const Offset(0, 2)), Paint()..color = Colors.black54);
      c.drawRRect(
          shape,
          brush
            ..color = p.isEmpty
                ? accent.withOpacity(.12)
                : back
                    ? const Color(0xff191422)
                    : Color.lerp(Colors.white, accent, .085)!);
      if (p.isNotEmpty) {
        final v = p[j];
        if (back) {
          cover(
              c,
              Rect.fromLTWH(rect.left + w * .04, rect.center.dy - w * .46,
                  w * .92, w * .92),
              theme);
        } else {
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
            const Color(0xff201633),
            const Color(0xffc01742),
            const Color(0xff006857),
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
          if (!area.isEmpty) {
            final id = (v.rank - 1) % 6;
            final sw = rock.width / 3, sh = rock.height / 2;
            final bounds = theme == 6 ? Size(sw, sh) : const Size.square(1);
            final dest = Alignment.center.inscribe(
                applyBoxFit(BoxFit.contain, bounds, area.size).destination,
                area);
            if (theme == 6) {
              c.drawRect(area, Paint()..color = const Color(0xff16090c));
              c.drawImageRect(
                  rock,
                  Rect.fromLTWH(id % 3 * sw, id ~/ 3 * sh, sw, sh).deflate(3),
                  dest,
                  Paint()..filterQuality = FilterQuality.medium);
            } else {
              cover(c, dest, theme);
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
                : back || p.isEmpty
                    ? accent.withOpacity(.64)
                    : Colors.black38);
    }

    for (int i = 0; i < s.piles.length; i++) {
      for (int j = 0; j < max(1, s.piles[i].length); j++) {
        if (drag == null || i != from || j < row) card(i, j);
      }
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
