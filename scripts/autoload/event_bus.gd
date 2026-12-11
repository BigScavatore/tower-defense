extends Node
## Tutti i segnali di gioco passano da qui: i sistemi non si chiamano direttamente tra loro.

# Fasi e ondate
signal phase_changed(phase: int)
signal prep_started(wave: int)
signal wave_started(wave: int)
signal wave_cleared()
signal wave_ended(wave: int)
signal wave_closed(wave: int)
signal wave_preview_ready(info: Dictionary)
signal game_over()
signal flag_unlocked(flag: StringName)

# Settori e sblocchi
signal sector_choice_requested(options: Array)
signal request_open_sector(id: StringName)
signal sector_opened(id: StringName)
signal sector_hover(id: StringName)
signal engineer_says(title: String, text: String)

# Ambiente e conseguenze a lungo termine
signal environment_changed()
signal request_fill_pond(cell: Vector2i)
signal terrain_selected(cell: Vector2i)
signal consequence_logged(entry: Dictionary)

# Economia
signal money_changed(money: float)
signal shutdown_applied(count: int)

# Base
signal base_health_changed(hp: int, max_hp: int)

# Nemici
signal enemy_spawned(enemy: Node)
signal enemy_damaged(enemy: Node, source: Node, amount: float)
signal enemy_killed(enemy: Node, killer: Node)
signal enemy_reached_base(enemy: Node)

# Strutture
signal structure_built(s: Node)
signal structure_removed(s: Node)
signal tower_fired(s: Node, target_pos: Vector2)

# Effetti grafici (solo visualizzazione)
signal fx_shot(from: Vector2, to: Vector2, kind: StringName)

# Interfaccia e comandi (l'interfaccia chiede, il controller esegue)
signal mode_changed(mode: int, def: Resource)
signal request_mode(mode: int, def: Resource)
signal structure_selected(s: Node)
signal request_select(s: Node)
signal request_demolish(s: Node)
signal request_repair(s: Node)
signal request_focus(world_pos: Vector2)
signal request_pause(paused: bool)
signal request_speed(speed: int)
signal pause_changed(paused: bool)
signal speed_changed(speed: int)
signal cursor_info(lines: Array)
signal request_new_game()
signal request_overview()
signal request_layer(layer: String)
signal layer_changed(layer: String)
signal forecast_updated(value: float)
signal energy_updated(info: Dictionary)
