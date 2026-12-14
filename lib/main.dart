import 'dart:async';
import 'dart:js_interop';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flame/game.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'board.dart';
import 'spider.dart';

@JS('sessionTrack')
external void track(int index);
late SharedPreferences prefs;
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  atlas = (await (await ui.instantiateImageCodec(
              (await rootBundle.load('art.png')).buffer.asUint8List()))
          .getNextFrame())
      .image;
  runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Spider Sessions',
      theme: ThemeData.dark(useMaterial3: true),
      home: const Home()));
}

const styles = [
  'Gótico',
  'Black Metal',
  'Folk Metal',
  'Techno',
  'Disco',
  'Axé Music',
  'Rock'
];
const colors = [
  0xffdba0ff,
  0xffd7dfef,
  0xff70ecaa,
  0xff55ecff,
  0xffff94ce,
  0xffffc651,
  0xffff777c
];

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _Home();
}

class _Home extends State<Home> {
  int index = 0, decks = 2, suits = 1;
  bool sound = true, playing = false;
  TableGame? board;
  Spider get s => board!.s;
  final clock = Stopwatch();
  Color get color => Color(colors[index]);
  int stat(String key) => prefs.getInt(key) ?? 0;
  String time(int t) => '${t ~/ 60}:${(t % 60).toString().padLeft(2, "0")}';
  void message(String text) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
          SnackBar(content: Text(text), duration: const Duration(seconds: 3)));
  }

  void music() {
    track(sound ? index : -1);
  }

  void change() {
    if (s.won) {
      clock.stop();
      prefs.setInt('wins', stat('wins') + 1);
      final key = 'best$decks$suits';
      if (!prefs.containsKey(key) || stat(key) > clock.elapsed.inSeconds) {
        prefs.setInt(key, clock.elapsed.inSeconds);
      }
    }
    setState(() {});
  }

  void begin() {
    prefs.setInt('games', stat('games') + 1);
    board = TableGame(Spider(decks, suits), index, color, change);
    clock
      ..reset()
      ..start();
    music();
    setState(() => playing = true);
  }

  Future<void> menu() async {
    if (!s.won &&
        await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                        title: const Text('Encerrar partida?'),
                        content: const Text(
                            'A partida atual ficará sem vitória nas estatísticas.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(c),
                              child: const Text('Continuar')),
                          FilledButton(
                              onPressed: () => Navigator.pop(c, true),
                              child: const Text('Encerrar'))
                        ])) !=
            true) return;
    clock.stop();
    track(-1);
    setState(() => playing = false);
  }

  Widget icon(IconData i, String tip, VoidCallback f) =>
      IconButton(tooltip: tip, onPressed: f, icon: Icon(i, color: color));
  Widget get audio =>
      icon(sound ? Icons.volume_up : Icons.volume_off, 'Som', () {
        setState(() => sound = !sound);
        music();
      });
  Widget choices(String title, List<int> values, int value,
          ValueChanged<int> update) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Text(title),
        const SizedBox(width: 10),
        for (final x in values)
          Padding(
              padding: const EdgeInsets.all(3),
              child: ChoiceChip(
                  showCheckmark: false,
                  selectedColor: color.withOpacity(.28),
                  label: Text('$x'),
                  selected: x == value,
                  onSelected: (_) => setState(() => update(x))))
      ]);
  Widget lobby(double width) {
    final cols = width >= 900
        ? 7
        : width >= 590
            ? 4
            : 3;
    final tile = ((width - 40) / cols - 10).clamp(70.0, 148.0);
    final best = 'best$decks$suits';
    return Center(
        child: SingleChildScrollView(
            padding: const EdgeInsets.all(15),
            child: Column(children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.graphic_eq, color: color),
                Text('   PACIÊNCIA   /   VOL. 01   ',
                    style: TextStyle(color: color, letterSpacing: 2)),
                audio
              ]),
              FittedBox(
                  child: Text('SPIDER SESSIONS',
                      style: TextStyle(
                          fontSize: width < 600 ? 42 : 78,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          letterSpacing: -2))),
              const SizedBox(height: 12),
              const Text(
                  'Escolha um álbum para ouvir a trilha e trocar o baralho'),
              const SizedBox(height: 24),
              Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 9,
                  runSpacing: 10,
                  children: [
                    for (int i = 0; i < 7; i++)
                      InkWell(
                          onTap: () {
                            setState(() => index = i);
                            music();
                          },
                          child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: tile,
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                  color: i == index ? color : Colors.white10,
                                  borderRadius: BorderRadius.circular(9)),
                              child: Column(children: [
                                ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: AspectRatio(
                                        aspectRatio: 1,
                                        child: CustomPaint(painter: Album(i)))),
                                Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 9),
                                    child: FittedBox(
                                        child: Text(styles[i],
                                            style: TextStyle(
                                                color: i == index
                                                    ? Colors.black
                                                    : Colors.white,
                                                fontWeight: FontWeight.bold))))
                              ])))
                  ]),
              const SizedBox(height: 25),
              Wrap(alignment: WrapAlignment.center, spacing: 32, children: [
                choices('Baralhos', [1, 2], decks, (x) => decks = x),
                choices('Naipes', [1, 2, 4], suits, (x) => suits = x)
              ]),
              const SizedBox(height: 22),
              FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: Colors.black,
                      minimumSize: const Size(265, 54)),
                  onPressed: begin,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('JOGAR',
                      style: TextStyle(
                          letterSpacing: 2, fontWeight: FontWeight.w900))),
              const SizedBox(height: 22),
              Text(
                  '${stat("games")} partidas    •    ${stat("wins")} vitórias    •    Recorde do modo  ${prefs.containsKey(best) ? time(stat(best)) : "—"}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70))
            ])));
  }

  Widget table() {
    final g = board!;
    return Column(children: [
      Row(children: [
        icon(Icons.arrow_back, 'Menu', menu),
        Expanded(
            child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(styles[index].toUpperCase(),
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2)))),
        StreamBuilder(
            stream: Stream.periodic(const Duration(seconds: 1), (n) => n),
            builder: (_, snap) => Text(
                '${time(clock.elapsed.inSeconds)}    •    ${s.history.length} jogadas    •    ${s.runs}/${decks * 4}')),
        audio
      ]),
      Expanded(
          child: s.won
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.emoji_events, size: 72, color: color),
                  const Text('Você venceu!', style: TextStyle(fontSize: 36)),
                  FilledButton(
                      onPressed: menu, child: const Text('Voltar aos álbuns'))
                ]))
              : Listener(
                  onPointerDown: (e) => g.down(e.localPosition),
                  onPointerMove: (e) => g.move(e.localPosition),
                  onPointerUp: (_) => g.up(),
                  onPointerCancel: (_) => g.reset(),
                  behavior: HitTestBehavior.opaque,
                  child: GameWidget(game: g))),
      if (!s.won)
        SafeArea(
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          icon(Icons.undo, 'Desfazer', () {
            g.reset();
            if (s.history.isNotEmpty) {
              s.history.removeLast()();
              change();
            }
          }),
          icon(Icons.lightbulb_outline, 'Dica', () {
            g.reset();
            final h = s.hint();
            if (h == null) {
              message(s.stock.isEmpty
                  ? 'Tente desfazer uma jogada.'
                  : 'Distribua outra rodada.');
            } else {
              g.from = h.$1;
              g.row = h.$2;
              g.target = h.$3;
              message('Coluna ${h.$1 + 1} → coluna ${h.$3 + 1}');
            }
          }),
          icon(
              Icons.help_outline,
              'Regras',
              () => message(
                  'Empilhe em ordem decrescente. Mova grupos do mesmo naipe. Complete do K ao A.')),
          FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: color, foregroundColor: Colors.black),
              onPressed: s.stock.isEmpty
                  ? null
                  : () {
                      g.reset();
                      if (s.deal()) {
                        change();
                      } else {
                        message('Preencha as colunas vazias primeiro.');
                      }
                    },
              icon: const Icon(Icons.layers),
              label: Text('Distribuir  ·  ${s.stock.length ~/ s.piles.length}'))
        ]))
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: Container(
          decoration: BoxDecoration(
              gradient: RadialGradient(
                  center: const Alignment(0, -.55),
                  radius: 1.1,
                  colors: [
                Color.lerp(const Color(0xff100c19), color, .21)!,
                const Color(0xff090910)
              ])),
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: LayoutBuilder(
                      builder: (_, box) =>
                          playing ? table() : lobby(box.maxWidth))))));
}
