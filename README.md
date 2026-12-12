# Wasteland — tower defense gestionale tra gli asteroidi

Prototipo giocabile in **Godot 4.7** (GDScript). Grafica in pixel art bianco e nero, stile sala giochi (disegni in `assets/pixelart/`). Apri la cartella con Godot 4.7.x e premi
Play (F5). Una sola partita persistente: si salva da sola all'inizio di ogni preparazione e
si ricarica all'avvio.

## Come si gioca
- **Preparazione** (nessun limite di tempo): costruisci, poi premi **Avvia ondata** [Invio].
- **Ondata**: Pausa [Spazio], velocità x1/x2/x3 [F1/F2/F3]. In pausa si può costruire.
- Modalità (scritta in alto al centro): Costruisci [B], Rete [C], Ispeziona [I], Demolisci [X].
  In Costruisci i tasti 1-9 scelgono la struttura. Clic destro / Esc tornano a Ispeziona.
- Livelli di visualizzazione (uno alla volta): Rete [E], Rifornimenti [R], Calore [H]
  (H passa da passaggi a uccisioni a sfondamenti).
- **Panoramica** [Tab]: bilancio, tabella strutture, logistica, problemi (mette in pausa).
  Da qui si può anche iniziare una **Nuova partita**.
- Camera: WASD / frecce o tasto centrale del mouse; rotellina per lo zoom.

Ogni mappa è un asteroide di una costellazione; le torri sono navicelle. Ogni scelta ha anche
**effetti a lungo termine** (ghiaccio, detriti orbitali, stabilità dell'asteroide): spianare il
ghiaccio dà spazio subito ma toglie raffreddamento dopo, le trivelle danno soldi ma provocano
scosse e fratture, le esplosioni riempiono l'orbita di detriti. Le cause degli effetti sono nel
registro della Panoramica, scheda Ambiente. Vedi `DECISIONI.md`.

Sblocco progressivo: ondate 1-2 solo Mitragliera e Cannone; ondata 3 energia; ondata 5
munizioni e primo settore; ondata 7 manutenzione e usura; ondata 8 volanti e Antiaereo.

## Struttura
| Cartella | Contenuto |
|---|---|
| `scenes/` | `main.tscn` (mondo, sistemi, interfaccia) |
| `scripts/autoload/` | `GameState` (soldi, ondata, fase), `EventBus` (segnali), `Stats` (registro) |
| `scripts/systems/` | Ondate, Energia, Munizioni, Economia, Usura, Settori, Sblocchi, Mappa di calore, Salvataggio |
| `scripts/world/` | Mappa (TileMapLayer), strutture, nemici, camera |
| `scripts/view/` | Sola grafica: segnaposto (`art.gd`), viste di strutture/nemici, effetti, livelli |
| `scripts/data/` | Classi Resource dei dati |
| `data/` | **Tutti i valori di bilanciamento** (`.tres`): strutture, nemici, ondate, settori, sblocchi, `balance.tres` |
| `ui/` | Interfaccia, tavolozza (`palette.gd`) e tema |
| `assets/` | Font e sprite sostitutivi (vedi `assets/sprites/README.md`) |
| `tests/` | Test automatici (non fanno parte del gioco) |

Le scelte non specificate nel documento di progetto sono in `DECISIONI.md`.

## Test
```bash
godot --headless --path . -s tests/smoke_test.gd
godot --headless --path . -s tests/balance_sim.gd -- 20 south
```
`tests/art_export.gd -- <cartella>` esporta tutti gli sprite segnaposto in PNG.
Il primo verifica tutti i sistemi; il secondo fa giocare un "giocatore automatico" semplice e
stampa l'andamento per ondata (utile per il bilanciamento). Entrambi cancellano il salvataggio.
