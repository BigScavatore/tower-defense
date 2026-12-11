# Sprite

Ogni elemento grafico ha un nome. Se in questa cartella c'è un PNG con quel nome, il gioco lo
usa al posto del segnaposto generato da `scripts/view/art.gd`. Dimensioni in pixel (prima
dell'ingrandimento x3).

| File | Dimensione | Cosa |
|---|---|---|
| `tiles.png` | 96x16 | Striscia: erba, erba variante, percorso, giacimento, vuoto, sentiero futuro |
| `structure_base.png` | 32x32 | Base |
| `tower_machinegun.png` | 16x16 | Mitragliera |
| `tower_cannon.png` | 16x16 | Cannone |
| `tower_laser.png` | 16x16 | Laser |
| `tower_antiair.png` | 16x16 | Antiaereo |
| `tower_slow.png` | 16x16 | Rallentatore |
| `building_generator.png` | 16x16 | Generatore |
| `building_pylon.png` | 16x16 | Traliccio |
| `building_factory.png` | 16x16 | Fabbrica di munizioni |
| `building_depot.png` | 16x16 | Deposito |
| `building_mine.png` | 16x16 | Miniera |
| `enemy_basic.png` / `enemy_basic_hurt.png` | 16x16 | Nemico Base (normale / ferito) |
| `enemy_fast.png` / `enemy_fast_hurt.png` | 16x16 | Veloce |
| `enemy_armored.png` / `enemy_armored_hurt.png` | 16x16 | Corazzato |
| `enemy_flying.png` / `enemy_flying_hurt.png` | 16x16 | Volante |
| `icon_energy.png` | 8x8 | Fulmine: niente energia |
| `icon_ammo.png` | 8x8 | Cassa: niente munizioni |
| `icon_wrench.png` | 8x8 | Chiave: usura sotto il 50% |
| `icon_stop.png` | 8x8 | Struttura ferma |
| `icon_lock.png` | 16x16 | Settore bloccato |
| `portrait_engineer.png` | 32x32 | Ritratto dell'ingegnera |

Il nome di ogni sprite di struttura/nemico è il campo `sprite_name` del relativo file in `data/`.
