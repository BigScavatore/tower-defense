# DECISIONI

Scelte non specificate nel documento di progetto. Criterio: la soluzione più semplice e
leggibile per il giocatore.

## Tecnica
- **Renderer "Compatibilità" (OpenGL)** invece di Forward+: il gioco è 2D pixel art, così gira
  su più macchine (anche integrate) senza differenze visive.
- **Risoluzione di riferimento 1280x720**, stretch `canvas_items`/`expand`. Filtro "nearest" globale.
- **Grafica segnaposto generata via codice** (`scripts/view/art.gd`). Ogni sprite ha un nome;
  se esiste `assets/sprites/<nome>.png` viene usato al posto del segnaposto (elenco in
  `assets/sprites/README.md`).
- **Carattere dei titoli**: Press Start 2P (licenza OFL, in `assets/fonts/`). Numeri e testi
  usano il carattere predefinito di Godot, pulito e leggibile.
- **Tavolozza**: 17 colori in `ui/palette.gd`; i file di dati indicano il colore per nome.
- Test automatici: `tests/smoke_test.gd` (headless) e `tests/screenshot.gd`. Non fanno parte del gioco.

## Mappa
- Mappa a croce di 5 settori 16x12 (centrale + N, S, E, O). Le zone d'angolo sono vuote.
- **Base 2x2** al centro del settore centrale.
- Percorsi fissi definiti come punti di svolta nei file dei settori. Il settore Ovest
  **prolunga** il percorso centrale (l'ingresso si sposta più lontano), gli altri aggiungono
  un nuovo ingresso.
- I percorsi dei settori non ancora aperti sono disegnati come **sentiero tratteggiato**: non
  ci si può costruire sopra, così il giocatore vede già dove passeranno i nemici in futuro.
- Gli **ingressi attivi** sono segnati da una freccia rossa lampeggiante.
- I giacimenti di minerale si possono usare solo per le Miniere.

## Combattimento
- Colpi istantanei (nessun proiettile fisico): più leggibile e più semplice da bilanciare.
  Il Cannone applica il danno ad area sul bersaglio.
- Le torri mirano al nemico più avanti lungo il percorso.
- Camera: WASD/frecce o tasto centrale per spostarsi, rotellina per lo zoom a scatti interi
  (x2..x5, default x3) per mantenere i pixel nitidi.
