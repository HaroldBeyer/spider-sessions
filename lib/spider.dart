typedef CardId = ({int rank, int suit});

class Spider {
  final int decks;
  final List<List<CardId>> piles;
  final List<int> hidden;
  final List<CardId> stock;
  final history = <void Function()>[];
  int runs = 0;
  Spider(this.decks, int suits)
      : piles = List.generate(decks == 1 ? 7 : 10, (_) => []),
        hidden = List.filled(decks == 1 ? 7 : 10, 0),
        stock = List.generate(
            decks * 52, (i) => (rank: i % 13 + 1, suit: i ~/ 13 % suits))
          ..shuffle() {
    for (int i = 0; i < (decks == 1 ? 31 : 54); i++) {
      piles[i % piles.length].add(stock.removeLast());
    }
    for (int i = 0; i < piles.length; i++) {
      hidden[i] = piles[i].length - 1;
    }
  }
  bool get won => runs == 4 * decks;
  bool get blocked =>
      !won &&
      (stock.isEmpty || piles.any((p) => p.isEmpty)) &&
      _moves().isEmpty;
  bool movable(int i, int j) {
    final p = piles[i];
    if (j < hidden[i] || j >= p.length) return false;
    for (int k = j + 1; k < p.length; k++) {
      if (p[k].suit != p[k - 1].suit || p[k].rank + 1 != p[k - 1].rank) {
        return false;
      }
    }
    return true;
  }

  bool valid(int i, int j, int d) =>
      i != d &&
      movable(i, j) &&
      (piles[d].isEmpty || piles[d].last.rank == piles[i][j].rank + 1);
  (int, int, int)? _reverse;
  void save() {
    final reverse = _reverse;
    _reverse = null;
    final old = [
          for (final p in piles) [...p]
        ],
        h = [...hidden],
        s = [...stock],
        r = runs;
    history.add(() {
      _reverse = reverse;
      completed.clear();
      revealed.clear();
      piles.setAll(0, old);
      hidden.setAll(0, h);
      stock
        ..clear()
        ..addAll(s);
      runs = r;
    });
  }

  final completed = <(int, List<CardId>)>[];
  final revealed = <int>{};
  void finish() {
    completed.clear();
    revealed.clear();
    for (int i = 0; i < piles.length; i++) {
      final p = piles[i];
      while (p.isNotEmpty) {
        if (hidden[i] >= p.length) {
          hidden[i] = p.length - 1;
          revealed.add(i);
        }
        if (!movable(i, p.length - 13)) break;
        completed.add((i, p.sublist(p.length - 13)));
        p.removeRange(p.length - 13, p.length);
        runs++;
      }
    }
  }

  bool move(int i, int j, int d) {
    if (!valid(i, j, d)) return false;
    save();
    _reverse = (d, piles[d].length, i);
    piles[d].addAll(piles[i].skip(j));
    piles[i].removeRange(j, piles[i].length);
    finish();
    return true;
  }

  bool deal() {
    if (stock.isEmpty || piles.any((p) => p.isEmpty)) return false;
    save();
    for (final p in piles) {
      p.add(stock.removeLast());
    }
    finish();
    return true;
  }

  // A weak move can still be legal. Losing must not depend on hint scores.
  Iterable<(int, int, int)> _moves() sync* {
    for (int i = 0; i < piles.length; i++) {
      for (int j = piles[i].length - 1; j >= hidden[i] && movable(i, j); j--) {
        for (int d = 0; d < piles.length; d++) {
          if (i == d) continue;
          if (piles[d].isEmpty
              ? j > 0
              : piles[d].last.rank == piles[i][j].rank + 1) {
            yield (i, j, d);
          }
        }
      }
    }
  }

  (int, int, int)? hint() {
    (int, int, int)? best;
    int high = 0;
    final needsSpace = stock.isNotEmpty && piles.any((p) => p.isEmpty);
    for (final move in _moves()) {
      final (i, j, d) = move;
      final src = piles[i], dst = piles[d];
      final reveals = j == hidden[i] && j > 0;
      final splits = j > hidden[i] && movable(i, j - 1);
      final same = dst.isNotEmpty && dst.last.suit == src[j].suit;
      final count = src.length - j;
      final completes =
          same && src.last.rank == 1 && movable(d, dst.length + count - 13);
      if (completes) return move;
      if (move == _reverse) continue;
      // Only break a suited run when that makes a deal possible.
      if (splits && !(needsSpace && dst.isEmpty)) continue;
      int score = 0;
      if (reveals) score += 500;
      if (j == 0) score += needsSpace ? 0 : 160;
      if (same) score += 260 + count * 3;
      if (dst.isEmpty) {
        if (needsSpace) score += splits ? 5 : 90;
        if (!reveals) score -= splits ? 2 : 35;
      }
      // Reward uncovering a visible card that immediately fits another run.
      if (j > hidden[i] && !splits) {
        final exposed = src[j - 1];
        for (int k = 0; k < piles.length; k++) {
          if (k == i || k == d || piles[k].isEmpty) continue;
          final top = piles[k].last;
          if (top.suit == exposed.suit &&
              (top.rank - exposed.rank).abs() == 1) {
            score += 110;
            break;
          }
        }
      }
      if (score > high) {
        high = score;
        best = move;
      }
    }
    return best;
  }
}
