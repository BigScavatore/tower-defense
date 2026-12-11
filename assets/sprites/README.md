# Sprite

Ogni elemento grafico ha un nome. Se in questa cartella c'è un PNG con quel nome, il gioco lo
usa al posto del segnaposto generato da `scripts/view/art.gd` (bianco e nero, alta definizione).

Per partire dai segnaposto attuali: `godot --headless --path . -s tests/art_export.gd -- <cartella>`
li salva tutti come PNG, da ridisegnare e copiare qui.

Una casella misura **64x64 px**. A zoom 1 la grafica è mostrata 1:1; con zoom più bassi viene
ridotta con filtro lineare e mipmap.

| File | Dimensione | Cosa |
|---|---|---|
| `tiles.png` | 384x64 | Striscia: suolo, suolo variante, strada, giacimento, terra di nessuno, sentiero futuro |
| `structure_base.png` | 128x128 | Base (cittadella con nucleo di cristallo) |
| `tower_machinegun.png` | 64x64 | Mitragliera |
| `tower_cannon.png` | 64x64 | Cannone |
| `tower_laser.png` | 64x64 | Laser (cristallo focalizzatore) |
| `tower_antiair.png` | 64x64 | Antiaereo |
| `tower_slow.png` | 64x64 | Rallentatore (obelisco runico) |
| `building_generator.png` | 64x64 | Generatore (reattore d'etere) |
| `building_pylon.png` | 64x64 | Traliccio |
| `building_factory.png` | 64x64 | Fabbrica di munizioni |
| `building_depot.png` | 64x64 | Deposito |
| `building_mine.png` | 64x64 | Miniera |
| `enemy_basic.png` / `enemy_basic_hurt.png` | 64x64 | Fante (normale / ferito) |
| `enemy_fast.png` / `enemy_fast_hurt.png` | 64x64 | Veloce |
| `enemy_armored.png` / `enemy_armored_hurt.png` | 64x64 | Corazzato |
| `enemy_flying.png` / `enemy_flying_hurt.png` | 64x64 | Volante |
| `icon_energy.png` | 24x24 | Fulmine: niente energia |
| `icon_ammo.png` | 24x24 | Cassa barrata: niente munizioni |
| `icon_wrench.png` | 24x24 | Chiave: usura sotto il 50% |
| `icon_stop.png` | 24x24 | Struttura ferma |
| `icon_lock.png` | 64x64 | Settore bloccato |
| `portrait_engineer.png` | 128x128 | Ritratto dell'ingegnera Kira |
| `decor_ruin.png`, `decor_wreck.png`, `decor_tree.png`, `decor_pillar.png`, `decor_rocks.png` | 128x128 | Decorazioni della terra di nessuno |

Il nome di ogni sprite di struttura/nemico è il campo `sprite_name` del relativo file in `data/`.
Usa solo toni di grigio (`ui/palette.gd`).
