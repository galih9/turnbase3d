extends Node3D
class_name Character

## Character controller for battle system
## Manages animations, stats, and camera markers

signal defeated
signal animation_finished(animation_name: String)

# References
@onready var animation_player: AnimationPlayer = $AnimationPlayer if has_node("AnimationPlayer") else null
@onready var camera_markers: Node3D = $CameraMarkers

# HP Bar UI
@onready var name_label: Label3D = $HPBarContainer/NameLabel if has_node("HPBarContainer/NameLabel") else null
@onready var hp_label: Label3D = $HPBarContainer/HPLabel if has_node("HPBarContainer/HPLabel") else null
@onready var hp_bar_fill: CSGBox3D = $HPBarContainer/HPBarBack/HPBarFill if has_node("HPBarContainer/HPBarBack/HPBarFill") else null
@onready var placeholder_mesh: CSGBox3D = $Model/Placeholder if has_node("Model/Placeholder") else null

# Properties
@export var stats: Stats
@export var character_name: String = "Character"
@export var is_player_controlled: bool = false

func _ready() -> void:
	# Connect stats signals if stats exist
	if stats:
		_update_hp_bar()
	
	# Update name label
	if name_label:
		name_label.text = character_name

## Initialize character with stats
func initialize(stats_resource: Stats, char_name: String, is_player: bool) -> void:
	stats = stats_resource
	character_name = char_name
	is_player_controlled = is_player
	
	if stats:
		stats.hp_changed.connect(_on_hp_changed)
	
	# Update UI
	if name_label:
		name_label.text = character_name
	_update_hp_bar()

## Play animation by name
func play_animation(anim_name: String) -> void:
	if animation_player and animation_player.has_animation(anim_name):
		animation_player.play(anim_name)
		# Wait for animation to finish
		await animation_player.animation_finished
		animation_finished.emit(anim_name)
	else:
		# Placeholder delay if no animation player
		await get_tree().create_timer(0.5).timeout
		animation_finished.emit(anim_name)

## Get specific camera marker
func get_camera_marker(marker_name: String) -> Marker3D:
	var marker_path = "CameraMarkers/" + marker_name
	if has_node(marker_path):
		var target_marker = get_node(marker_path) as Marker3D
		
		# Select a random child marker if available, except for IdleMarker
		if target_marker.get_child_count() > 0 and marker_name != "IdleMarker" and marker_name != "TargetMarker":
			var random_index = randi() % target_marker.get_child_count()
			return target_marker.get_child(random_index) as Marker3D
			
		return target_marker
	else:
		push_warning("Character '%s' missing camera marker: %s" % [character_name, marker_name])
		return null

## Take damage and play hurt animation
func take_damage(amount: int) -> int:
	if not stats:
		return 0
	
	var actual_damage = stats.take_damage(amount)
	
	# Play hurt animation (non-blocking)
	if actual_damage > 0:
		play_animation("hurt")
	
	return actual_damage

## Process status effects
func tick_status_effects() -> Array[Dictionary]:
	if stats:
		return stats.tick_status_effects()
	return []

## Apply status effect
func apply_status(effect_name: String, duration: int) -> void:
	if stats:
		stats.apply_status(effect_name, duration)

## Check if character is alive
func is_alive() -> bool:
	return stats and stats.is_alive()

## Handle defeat
func _on_defeated() -> void:
	play_animation("defeated")
	defeated.emit()

## Set team color (blue for player, red for enemy)
func set_team_color(is_player_team: bool) -> void:
	if not placeholder_mesh:
		return
	
	var material = StandardMaterial3D.new()
	if is_player_team:
		material.albedo_color = Color(0.3, 0.5, 1.0) # Blue
	else:
		material.albedo_color = Color(1.0, 0.3, 0.3) # Red
	
	placeholder_mesh.material = material

## Update HP bar display
func _update_hp_bar() -> void:
	if not stats:
		return
	
	# Update HP text
	if hp_label:
		hp_label.text = "%d/%d" % [stats.hp, stats.max_hp]
	
	# Update HP bar fill
	if hp_bar_fill:
		var hp_percent = float(stats.hp) / float(stats.max_hp) if stats.max_hp > 0 else 0.0
		# Scale the bar horizontally based on HP percentage
		hp_bar_fill.scale.x = max(0.01, hp_percent)
		# Offset position so it shrinks from right to left
		hp_bar_fill.position.x = - (1.0 - hp_percent) / 2.0
		
		# Color the HP bar (green -> yellow -> red)
		var bar_material = StandardMaterial3D.new()
		if hp_percent > 0.5:
			bar_material.albedo_color = Color(0.2, 1.0, 0.2) # Green
		elif hp_percent > 0.25:
			bar_material.albedo_color = Color(1.0, 1.0, 0.0) # Yellow
		else:
			bar_material.albedo_color = Color(1.0, 0.2, 0.2) # Red
		
		hp_bar_fill.material = bar_material

## Handle HP changed signal
func _on_hp_changed(_current: int, _maximum: int) -> void:
	_update_hp_bar()
