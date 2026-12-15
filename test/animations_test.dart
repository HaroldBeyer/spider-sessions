import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flame/game.dart';
import 'package:spider_sessions/encore.dart';
import 'package:spider_sessions/board.dart';
import 'package:spider_sessions/spider.dart';

void main() {
  testWidgets(
      'Portrait deal, reveal, run and last move render without changing cards',
      (tester) async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(Colors.purple, BlendMode.src);
    courtDark =
        courtLive = atlas = recorder.endRecording().toImageSync(120, 160);
    final s = Spider(2, 1);
    final game = TableGame(s, 6, Colors.purple, () {});
    game.onGameResize(Vector2(390, 640));
    expect(game.h, greaterThan(80));
    void frame(double t) {
      game.elapsed = t;
      final picture = ui.PictureRecorder();
      game.render(Canvas(picture));
      picture.endRecording().dispose();
    }

    for (final t in [0.0, .21, .56, 1.0]) {
      frame(t);
    }
    expect(s.stock.length, 50);
    s.piles[0] = [for (int i = 13; i > 1; i--) (rank: i, suit: 0)];
    s.hidden[0] = 0;
    s.stock.last = (rank: 1, suit: 0);
    expect(s.deal(), true);
    game.animate('deal');
    expect(s.completed.single.$2.length, 13);
    for (final t in [.12, .45, .86, 1.23, 1.8]) {
      frame(t);
    }
    s.history.removeLast()();
    expect(s.completed, isEmpty);
    s.piles[1].last = (rank: 1, suit: 0);
    expect(s.move(1, s.hidden[1], 0), true);
    expect(s.revealed, contains(1));
    game.animate('move');
    for (final t in [.2, .7, 1.0, 1.14, 1.35]) {
      frame(t);
    }
    expect(s.runs, 1);
    s.history.removeLast()();
    for (final p in s.piles.skip(1)) {
      p.clear();
    }
    s.piles[1].add((rank: 1, suit: 0));
    s.hidden.fillRange(0, s.hidden.length, 0);
    s.stock.clear();
    s.runs = 7;
    expect(s.move(1, 0, 0), true);
    expect(s.won, true);
    frame(.42);
    atlas.dispose();
  });
  testWidgets('Trophy waits for last run and returns to menu', (tester) async {
    bool closed = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Encore(
                color: Colors.purple,
                stats: '8 sequências',
                delay: 1,
                close: () => closed = true))));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Você venceu!'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Você venceu!'), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voltar aos álbuns'));
    expect(closed, true);
  });
}
