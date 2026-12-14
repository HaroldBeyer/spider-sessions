# Spider Sessions

[Paciência Spider no navegador](https://haroldbeyer.github.io/spider-sessions/), em Flutter Web e Flame, com sete álbuns ilustrados e trilhas originais sintetizadas por Web Audio.

Escolha um ou dois baralhos e 1, 2 ou 4 naipes. Arraste ou clique na origem e depois no destino. Empilhe em ordem decrescente. Para mover um grupo, todas as cartas dele precisam ser do mesmo naipe. Uma sequência completa do rei ao ás sai da mesa automaticamente. Preencha as colunas vazias antes de distribuir.

O modo curto tem 7 colunas e 3 rodadas. O clássico tem 10 colunas e 5 rodadas. Estatísticas ficam no navegador. Recarregar a página encerra a partida.

O ícone de fones abre controles separados para música e efeitos. As preferências ficam salvas no navegador. A dica só marca a origem e o destino. Para executar, toque nas duas colunas na ordem indicada ou arraste as cartas. Se não houver mais jogadas úteis nem como distribuir, você pode desfazer ou iniciar outra partida.

## Desenvolvimento

Com Flutter 3.22.3, execute `flutter pub get`, `flutter test` e `flutter run -d chrome`. A interface usa interoperabilidade JavaScript para áudio e requer o destino Web.

Para gerar a versão do GitHub Pages, execute `flutter build web --web-renderer canvaskit --pwa-strategy=none --base-href /spider-sessions/`. Publique o conteúdo de build/web na raiz da branch gh-pages.
