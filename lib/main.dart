import 'dart:async';
import 'dart:js_interop';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flame/game.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'board.dart';
import 'progress.dart';
import 'encore.dart';
import 'spider.dart';

@JS('setTableActive')
external void setTableActive(bool active);
@JS('sessionTrack')
external void track(int index);
@JS('sessionEffect')
external void fx(String name, int count);
late SharedPreferences prefs;
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  Future<ui.Image> load(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  final fonts = Future.wait(typefaces.map((name) async {
    final loader = FontLoader('Deck$name')
      ..addFont(rootBundle.load('fonts/$name.ttf'));
    await loader.load();
  }));
  final sheets = await Future.wait(
      ['art.png', 'court-dark.png', 'court-live.png'].map(load));
  await fonts;
  atlas = sheets[0];
  courtDark = sheets[1];
  courtLive = sheets[2];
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
  bool sound = prefs.getBool('music') ?? true,
      effects = prefs.getBool('effects') ?? true,
      playing = false;
  int lastRuns = 0;
  void effect(String name) {
    if (effects) fx(name, s.piles.length);
  }

  TableGame? board;
  (int, int, int)? suggestion;
  String notice = '';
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

  void change([String event = 'move']) {
    board!.animate(event);
    effect(event);
    if (s.won) {
      effect('win');
    } else if (s.blocked) {
      effect('loss');
    } else if (s.runs > lastRuns) {
      effect('run');
    }
    lastRuns = s.runs;
    if (s.blocked) {
      clock.stop();
    } else if (!s.won) {
      clock.start();
    }
    suggestion = null;
    notice = '';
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
    lastRuns = 0;
    suggestion = null;
    notice = '';
    prefs.setInt('games', stat('games') + 1);
    board = TableGame(Spider(decks, suits), index, color, change);
    clock
      ..reset()
      ..start();
    music();
    effect("deal");
    setTableActive(true);
    setState(() => playing = true);
  }

  Future<void> menu() async {
    if (!s.won &&
        !s.blocked &&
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
    setTableActive(false);
    setState(() => playing = false);
  }

  Widget icon(IconData i, String tip, VoidCallback f) =>
      IconButton(tooltip: tip, onPressed: f, icon: Icon(i, color: color));
  Widget get audio => icon(
      Icons.headphones,
      'Música e efeitos',
      () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          useSafeArea: true,
          builder: (ctx) => StatefulBuilder(
              builder: (ctx, refresh) => SafeArea(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Áudio',
                        style: TextStyle(
                            fontSize: 21, fontWeight: FontWeight.bold)),
                    SwitchListTile(
                        secondary:
                            Icon(sound ? Icons.music_note : Icons.music_off),
                        title: const Text('Música'),
                        subtitle: Text('Trilha • ${styles[index]}'),
                        value: sound,
                        onChanged: (v) {
                          refresh(() => sound = v);
                          prefs.setBool('music', v);
                          music();
                        }),
                    SwitchListTile(
                        secondary:
                            Icon(effects ? Icons.volume_up : Icons.volume_off),
                        title: const Text('Sons do jogo'),
                        subtitle: const Text('Cartas, dicas e resultados'),
                        value: effects,
                        onChanged: (v) {
                          refresh(() => effects = v);
                          prefs.setBool('effects', v);
                          fx(v ? 'pick' : 'mute', 1);
                        }),
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Pronto'))
                  ])))));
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
              const SizedBox(height: 10),
              Text(
                  decks == 1
                      ? 'Rápido • 52 cartas • 7 colunas • 4 sequências'
                      : 'Clássico • 104 cartas • 10 colunas • 8 sequências',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: color, fontWeight: FontWeight.bold)),
              const Text('Mais naipes aumentam a dificuldade.',
                  textAlign: TextAlign.center),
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
                '${time(clock.elapsed.inSeconds)}    •    ${s.history.length} jogadas')),
        audio
      ]),
      Expanded(
          child: Stack(fit: StackFit.expand, children: [
        IgnorePointer(
            ignoring: s.won,
            child: Listener(
                onPointerDown: (e) {
                  if (g.pointer != null) return;
                  g.pointer = e.pointer;
                  if (suggestion != null || notice.isNotEmpty) {
                    setState(() {
                      suggestion = null;
                      notice = '';
                    });
                  }
                  final preview = g.preview;
                  g.down(e.localPosition);
                  if (g.from >= 0) {
                    effect('pick');
                    if (preview != null &&
                        g.from == preview.$1 &&
                        g.row == preview.$2) {
                      g.preview = preview;
                      setState(() => notice =
                          'Agora toque na coluna ${preview.$3 + 1}, em verde.');
                    }
                  }
                },
                onPointerMove: (e) {
                  if (g.pointer != e.pointer) return;
                  g.move(e.localPosition);
                  if (g.drag != null) g.preview = null;
                },
                onPointerUp: (e) {
                  if (g.pointer != e.pointer) return;
                  g.pointer = null;
                  final dragging = g.drag != null;
                  final before = s.history.length;
                  g.up();
                  if (dragging && before == s.history.length) {
                    effect('invalid');
                    setState(() =>
                        notice = 'Movimento inválido. Tente outra coluna.');
                  }
                },
                onPointerCancel: (e) {
                  if (g.pointer == e.pointer) {
                    g.pointer = null;
                    g.reset();
                  }
                },
                behavior: HitTestBehavior.opaque,
                child: ClipRect(child: GameWidget(game: g)))),
        if (s.won)
          Encore(
              delay: g.finishAt,
              color: color,
              stats:
                  '${s.runs} sequências • ${s.history.length} jogadas • ${time(clock.elapsed.inSeconds)}',
              close: menu)
      ])),
      if (!s.won) controls(g)
    ]);
  }

  Widget controls(TableGame g) {
    final h = suggestion;
    if (s.blocked) {
      return SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Fim de jogo • Sem jogadas disponíveis'),
        Wrap(children: [
          if (s.history.isNotEmpty)
            TextButton(
                onPressed: () {
                  g.reset();
                  s.history.removeLast()();
                  change('undo');
                },
                child: const Text('Desfazer')),
          FilledButton(onPressed: begin, child: const Text('Nova partida'))
        ])
      ]));
    }
    final rounds = s.stock.length ~/ s.piles.length;
    final empty = s.piles.any((p) => p.isEmpty);
    final compact = MediaQuery.sizeOf(context).height < 460;
    final VoidCallback? deal = rounds == 0
        ? null
        : () {
            g.reset();
            if (s.deal()) {
              change('deal');
            } else {
              effect('invalid');
              setState(() {
                suggestion = null;
                notice = 'Coloque uma carta em cada coluna vazia primeiro.';
              });
            }
          };
    Widget action(IconData icon, String name, VoidCallback? fn,
            {bool primary = false}) =>
        Expanded(
            flex: primary ? 15 : 10,
            child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FilledButton(
                    onPressed: fn,
                    style: FilledButton.styleFrom(
                        backgroundColor: primary ? color : Colors.white12,
                        foregroundColor: primary ? Colors.black : Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13))),
                    child: SizedBox(
                        height: compact ? 46 : 62,
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(icon, size: compact ? 18 : 23),
                              FittedBox(
                                  child: Text(name,
                                      maxLines: 1,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)))
                            ])))));
    return SafeArea(
        top: false,
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Padding(
                padding: const EdgeInsets.fromLTRB(5, 0, 5, 5),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TableProgress(
                      theme: index,
                      accent: color,
                      runs: s.runs,
                      goal: decks * 4,
                      rounds: rounds,
                      capacity: decks == 1 ? 3 : 5,
                      deal: deal,
                      compact: compact),
                  if (h != null || notice.isNotEmpty || empty || rounds == 0)
                    Padding(
                        padding:
                            EdgeInsets.symmetric(vertical: compact ? 1 : 5),
                        child: Text(
                            h != null
                                ? 'Coluna ${h.$1 + 1} → ${h.$3 + 1}  •  Toque no amarelo e depois no verde'
                                : notice.isNotEmpty
                                    ? notice
                                    : rounds == 0
                                        ? 'Todas as cartas já estão na mesa.'
                                        : 'Preencha as colunas vazias para receber cartas.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 13,
                                color:
                                    h != null ? Colors.greenAccent : color))),
                  SizedBox(height: compact ? 2 : 6),
                  Row(children: [
                    action(
                        Icons.undo,
                        'Desfazer',
                        s.history.isEmpty
                            ? null
                            : () {
                                g.reset();
                                s.history.removeLast()();
                                change('undo');
                              }),
                    action(Icons.lightbulb_outline, 'Dica', () {
                      g.reset();
                      effect('hint');
                      setState(() {
                        g.skip();
                        final next = s.hint();
                        suggestion = next;
                        if (next == null) {
                          notice = rounds > 0 && !empty
                              ? 'Sem jogadas úteis. Toque em Novas cartas.'
                              : 'Sem jogadas úteis. Tente desfazer.';
                        } else {
                          g.preview = next;
                        }
                      });
                    }),
                    action(
                        Icons.help_outline,
                        'Regras',
                        () => showDialog<void>(
                            context: context,
                            builder: (c) => AlertDialog(
                                    title: const Text('Como jogar'),
                                    scrollable: true,
                                    content: Text(
                                        'Complete ${decks * 4} sequências do rei ao ás, todas do mesmo naipe.\n\nArraste uma carta ou toque nela e depois no destino. Coloque o 6 sobre o 7, por exemplo. Uma coluna vazia aceita qualquer carta.\n\nPara mover um grupo, ele deve estar em ordem decrescente e ter um único naipe.\n\nDica marca as cartas em amarelo e o destino em verde. Selecione a origem e o destino ou arraste a carta.\n\nToque na pilha de rodadas ou em Novas cartas para distribuir uma carta por coluna. Cada rei na área de sequências representa uma sequência completa. Preencha as colunas vazias antes de distribuir.'),
                                    actions: [
                                      TextButton(
                                          onPressed: () => Navigator.pop(c),
                                          child: const Text('Entendi'))
                                    ]))),
                    action(Icons.layers,
                        rounds == 0 ? 'Sem cartas' : 'Novas cartas', deal,
                        primary: true)
                  ])
                ]))));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(
          bottom: false,
          child: Container(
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
                              playing ? table() : lobby(box.maxWidth)))))));
}
