import 'dart:ui' as ui;
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spider_sessions/board.dart';
import 'package:spider_sessions/progress.dart';
import 'package:spider_sessions/spider.dart';

void main() {
  testWidgets('Piles deal and track both counters on small screens',
      (tester) async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(Colors.blue, BlendMode.src);
    atlas = recorder.endRecording().toImageSync(120, 160);
    final s = Spider(2, 1);
    s.piles[0] = [for (int i = 13; i > 1; i--) (rank: i, suit: 0)];
    s.hidden[0] = 0;
    s.stock.last = (rank: 1, suit: 0);
    Future<void> draw() => tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 310,
                child: TableProgress(
                    theme: 0,
                    accent: Colors.purple,
                    compact: false,
                    goal: 8,
                    runs: s.runs,
                    rounds: s.stock.length ~/ 10,
                    capacity: 5,
                    deal: () {
                      s.deal();
                    })))));
    await draw();
    expect(find.text('Rodadas  5/5'), findsOneWidget);
    await tester.tap(find.text('Rodadas  5/5'));
    await draw();
    await tester.pumpAndSettle();
    expect(find.text('Rodadas  4/5'), findsOneWidget);
    expect(find.text('Sequências  1/8'), findsOneWidget);
    s.history.removeLast()();
    await draw();
    await tester.pumpAndSettle();
    expect(find.text('Rodadas  5/5'), findsOneWidget);
    expect(find.text('Sequências  0/8'), findsOneWidget);
    atlas.dispose();
  });
  test('Horizontal drags stay visible and returning to origin cancels the drop',
      () {
    final s = Spider(2, 1);
    final g = TableGame(s, 0, Colors.red, () {});
    g.onGameResize(Vector2(390, 640));
    final start = Offset(19, g.y(0, s.hidden[0]) + 12);
    g.down(start);
    g.move(start + const Offset(-800, 0));
    expect(g.drag!.dx, greaterThan(-2));
    expect(g.target, -1);
    g.move(start + const Offset(800, 0));
    expect(g.drag!.dx, lessThan(355));
    expect(g.target, -1);
    g.move(start);
    g.up();
    expect(g.drag, isNull);
    expect(s.history, isEmpty);
  });
}
