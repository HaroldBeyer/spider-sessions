import 'package:flutter_test/flutter_test.dart';
import 'package:spider_sessions/spider.dart';

Spider table(List<List<int>> ranks) {
  final s = Spider(1, 1);
  s.stock.clear();
  for (int i = 0; i < 7; i++) {
    s.piles[i] = [
      for (final r in i < ranks.length ? ranks[i] : [13]) (rank: r, suit: 0)
    ];
    s.hidden[i] = 0;
  }
  return s;
}

void main() {
  test('Never split an ordered run just to change columns', () {
    final s = table([
      [9, 8, 7],
      [8]
    ]);
    expect(s.hint(), isNull);
    expect(s.blocked, false);
  });
  test('Finish K-A before revealing another card', () {
    final s = table([
      [12, 6],
      [7],
      [for (int i = 13; i > 1; i--) i],
      [1]
    ]);
    s.hidden[0] = 1;
    expect(s.hint(), (3, 0, 2));
  });
  test('Expose hidden cards before a simple join', () {
    final s = table([
      [5],
      [6],
      [11, 8],
      [9]
    ]);
    s.hidden[2] = 1;
    expect(s.hint(), (2, 1, 3));
  });
  test('No pointless shuffle to an empty column', () {
    final s = table([
      [4, 8],
      []
    ]);
    expect(s.hint(), isNull);
    s.hidden[0] = 1;
    expect(s.hint(), (0, 1, 1));
  });
  test('Fill empty column before a deal if only a split can do it', () {
    final s = table([
      [9, 8],
      []
    ]);
    s.stock.addAll(List.filled(7, (rank: 4, suit: 0)));
    expect(s.hint(), (0, 1, 1));
    expect(s.move(0, 1, 1), true);
    expect(s.hint(), isNull);
    expect(s.deal(), true);
  });
}
