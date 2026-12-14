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
      !won && (stock.isEmpty || piles.any((p) => p.isEmpty)) && hint() == null;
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
  void save() {
    final old = [
          for (final p in piles) [...p]
        ],
        h = [...hidden],
        s = [...stock],
        r = runs;
    history.add(() {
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

  (int, int, int)? hint() {
    for (int priority = 0; priority < 3; priority++) {
      for (int i = 0; i < piles.length; i++) {
        for (int j = hidden[i]; j < piles[i].length; j++) {
          for (int d = 0; d < piles.length; d++) {
            if (!valid(i, j, d)) continue;
            if (piles[d].isEmpty && j == 0) continue;
            if ((piles[d].isEmpty
                    ? 1
                    : piles[d].last.suit == piles[i][j].suit
                        ? 0
                        : 2) ==
                priority) return (i, j, d);
          }
        }
      }
    }
    return null;
  }
}
