# Sprite

Ogni elemento grafico ha un nome. Se in questa cartella c'è un PNG con quel nome, il gioco lo
usa al posto del segnaposto. I segnaposto sono pixel art in bianco e nero: personaggi, torri,
edifici, icone e Base sono disegnati a mano in `assets/pixelart/<nome>.txt`
(k nero, d grigio scuro, l grigio chiaro, w bianco, . vuoto; i nemici e il ritratto sono
composti dagli script in `tools/`), il resto è generato da
`scripts/view/art.gd`. I PNG vanno già ingranditi x2 (dimensioni a schermo indicate sotto),
con pixel netti e solo toni di grigio.

Per partire dai segnaposto attuali: `godot --headless --path . -s tests/art_export.gd -- <cartella>`
li salva tutti come PNG, da ridisegnare e copiare qui.

Una casella misura **64x64 px** a schermo (32x32 pixel di disegno, ingranditi x2).

| File | Dimensione | Cosa |
|---|---|---|
| `tiles.png` | 384x64 | Striscia: suolo, suolo variante, strada, giacimento, terra di nessuno, sentiero futuro |
| `structure_base.png` | 128x128 (64x64 pixel) | Base (cittadella con nucleo di cristallo) |
| `tower_machinegun Mitragliera |
| `tower_cannon Cannone |
| `tower_laser Laser (cristallo focalizzatore) |
| `tower_antiair Antiaereo |
| `tower_slow Rallentatore (obelisco runico) |
| `building_generator Generatore (reattore d'etere) |
| `building_pylon Traliccio |
| `building_factory Fabbrica di munizioni |
| `building_depot Deposito |
| `building_mine Miniera |
| `enemy_basic.png` / `enemy_basic_hurt.png` (+ `_b` per la seconda posa) | 64x96 | Fante: diavoletto (normale / ferito) |
| `enemy_fast.png` / `enemy_fast_hurt.png` | 64x96 | Veloce: segugio infernale |
| `enemy_armored.png` / `enemy_armored_hurt.png` | 64x96 | Corazzato: bruto corazzato |
| `enemy_flying.png` / `enemy_flying_hurt.png` | 64x96 | Volante: gargoyle |
| `icon_energy.png` | 24x24 | Fulmine: niente energia |
| `icon_ammo.png` | 24x24 | Cassa barrata: niente munizioni |
| `icon_wrench.png` | 24x24 | Chiave: usura sotto il 50% |
| `icon_stop.png` | 24x24 | Struttura ferma |
| `icon_lock Settore bloccato |
| `portrait_engineer.png` | 128x128 | Ritratto dell'ingegnera Kira |
| `decor_ruin.png`, `decor_wreck.png`, `decor_tree.png`, `decor_pillar.png`, `decor_rocks.png` | 128x128 | Decorazioni della terra di nessuno |

Il nome di ogni sprite di struttura/nemico è il campo `sprite_name` del relativo file in `data/`.
Usa solo toni di grigio (`ui/palette.gd`).
