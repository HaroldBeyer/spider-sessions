import 'package:flutter_test/flutter_test.dart';
import 'package:spider_sessions/spider.dart';

void main() {
  for (final decks in [1, 2]) {
    for (final suits in [1, 2, 4]) {
      test('$decks decks $suits suits', () {
        final s = Spider(decks, suits);
        final initial = [...s.stock, ...s.piles.expand((p) => p)];
        expect(initial.length, 52 * decks);
        expect(initial.toSet().length, suits * 13);
        final n = s.stock.length;
        expect(s.deal(), true);
        s.history.removeLast()();
        expect(s.stock.length, n);
        expect([...s.stock, ...s.piles.expand((p) => p)], initial);
      });
    }
  }
  test('complete and undo', () {
    final s = Spider(1, 1);
    s.piles[0] = [for (int i = 13; i > 1; i--) (rank: i, suit: 0)];
    s.hidden[0] = 0;
    s.piles[1].last = (rank: 1, suit: 0);
    final j = s.hidden[1];
    expect(s.move(1, j, 0), true);
    expect(s.runs, 1);
    expect(s.hidden[1], j - 1);
    expect(s.deal(), false);
    s.history.removeLast()();
    expect(s.runs, 0);
    expect(s.hidden[1], j);
  });
  test('mixed run cannot move', () {
    final s = Spider(2, 2);
    s.piles[0] = [(rank: 4, suit: 1), (rank: 3, suit: 0)];
    s.hidden[0] = 0;
    expect(s.movable(0, 0), false);
  });
  test('No moves is only a loss if dealing is impossible', () {
    final s = Spider(1, 1);
    for (int i = 0; i < s.piles.length; i++) {
      s.piles[i] = [(rank: 5, suit: 0)];
      s.hidden[i] = 0;
    }
    expect(s.blocked, false);
    s.stock.clear();
    expect(s.blocked, true);
    s.piles[2].last = (rank: 6, suit: 0);
    expect(s.blocked, false);
    s.runs = 4;
    expect(s.blocked, false);
  });
  test('Repeated hints never change the tableau', () {
    final s = Spider(2, 2);
    s.piles[0].last = (rank: 8, suit: 0);
    s.piles[1].last = (rank: 9, suit: 0);
    final before = s.piles.toString();
    expect(s.hint(), isNotNull);
    expect(s.hint(), s.hint());
    expect(s.piles.toString(), before);
    expect(s.history, isEmpty);
  });
}
