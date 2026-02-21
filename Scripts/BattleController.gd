extends Node
class_name BattleController

## Main battle state machine controller
## Manages battle flow, turn order, and state transitions

signal battle_started
signal battle_ended(winning_team: Team)
signal state_changed(old_state: BattleState, new_state: BattleState)
signal action_finished
signal damage_applied(target: Character, damage: int)

# Battle states enum
enum BattleState {
	INTRO,
	SPAWN,
	TURN_START,
	ACTION_SELECTION,
	TARGET_SELECTION,
	ACTION_EXECUTION,
	POST_ACTION,
	CHECK_VICTORY,
	END_BATTLE
}

# References
@onready var camera_rig: CameraRig = get_node("../CameraRig")
@onready var team_a: Team = get_node("../TeamA")
@onready var team_b: Team = get_node("../TeamB")
@onready var battle_ui = get_node("../BattleUI")
@onready var idle_timer: Timer = get_node("../IdleTimer")

# State
var current_state: BattleState = BattleState.INTRO
var turn_order: Array[Character] = []
var current_turn_index: int = 0
var current_character: Character = null
var selected_target: Character = null
var selected_action: String = ""

# Target selection
var potential_targets: Array[Character] = []
var target_index: int = 0

func _ready() -> void:
	print("[BattleController] Initializing battle system")
	
	# Connect UI signals
	if battle_ui:
		battle_ui.action_selected.connect(_on_action_selected)
		battle_ui.target_confirmed.connect(_on_target_confirmed)
		battle_ui.target_cycled.connect(_on_target_cycled)
	
	# Connect team signals
	team_a.team_defeated.connect(_on_team_defeated.bind(team_a))
	team_b.team_defeated.connect(_on_team_defeated.bind(team_b))
	
	# Configure idle timer (Currently Disabled by Request)
	# idle_timer.timeout.connect(_on_idle_timer_timeout)
	# idle_timer.wait_time = 3.0
	
	# Start battle after brief delay
	await get_tree().create_timer(0.5).timeout
	start_battle()

func _input(event: InputEvent) -> void:
	# Handle target cycling in TARGET_SELECTION state
	if current_state == BattleState.TARGET_SELECTION:
		if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
			cycle_target(-1) # Go previous
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
			cycle_target(1) # Go next
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_accept"):
			confirm_target()
			get_viewport().set_input_as_handled()

## Start the battle
func start_battle() -> void:
	print("[BattleController] Battle starting!")
	battle_started.emit()
	change_state(BattleState.INTRO)

## Change battle state
func change_state(new_state: BattleState) -> void:
	var old_state = current_state
	current_state = new_state
	
	print("[BattleController] State: %s -> %s" % [BattleState.keys()[old_state], BattleState.keys()[new_state]])
	state_changed.emit(old_state, new_state)
	
	# Execute state logic
	match current_state:
		BattleState.INTRO:
			_intro_state()
		BattleState.SPAWN:
			_spawn_state()
		BattleState.TURN_START:
			_turn_start_state()
		BattleState.ACTION_SELECTION:
			_action_selection_state()
		BattleState.TARGET_SELECTION:
			_target_selection_state()
		BattleState.ACTION_EXECUTION:
			_action_execution_state()
		BattleState.POST_ACTION:
			_post_action_state()
		BattleState.CHECK_VICTORY:
			_check_victory_state()
		BattleState.END_BATTLE:
			_end_battle_state()

## INTRO state - Play intro camera animation
func _intro_state() -> void:
	print("[BattleController] Playing intro...")
	
	# Move camera to wide view of battlefield
	var wide_marker = team_a.get_team_marker("WideMarker")
	if wide_marker:
		camera_rig.move_to_marker(wide_marker, 2.0)
	
	await get_tree().create_timer(1.0).timeout
	change_state(BattleState.SPAWN)

## SPAWN state - Spawn characters into slots
func _spawn_state() -> void:
	print("[BattleController] Spawning characters...")
	
	# In a real implementation, you'd spawn characters here
	# For now, we'll create test characters
	_create_test_teams()
	
	await get_tree().create_timer(0.5).timeout
	
	# Build turn order
	build_turn_order()
	
	change_state(BattleState.TURN_START)

## TURN_START state - Start a character's turn
func _turn_start_state() -> void:
	# Get current character
	if current_turn_index >= turn_order.size():
		current_turn_index = 0
	
	current_character = turn_order[current_turn_index]
	
	print("[BattleController] Turn: %s" % current_character.character_name)
	
	# Announce Turn HUD
	if battle_ui and battle_ui.has_method("announce_turn"):
		battle_ui.announce_turn(current_character.is_player_controlled)
	
	# Focus camera on current character
	var idle_marker = current_character.get_camera_marker("IdleMarker")
	if idle_marker:
		camera_rig.snap_to_marker(idle_marker)
	
	# Play idle animation
	current_character.play_animation("idle")
	
	await get_tree().create_timer(0.3).timeout
	
	# If AI controlled, make decision
	if not current_character.is_player_controlled:
		await _ai_turn()
	else:
		change_state(BattleState.ACTION_SELECTION)

## ACTION_SELECTION state - Show action menu
func _action_selection_state() -> void:
	print("[BattleController] Action selection for %s" % current_character.character_name)
	
	if battle_ui:
		battle_ui.show_action_menu(current_character)
	
	# Reset idle timer (Disabled)
	# idle_timer.start()

## TARGET_SELECTION state - Select target
func _target_selection_state() -> void:
	print("[BattleController] Target selection...")
	
	# idle_timer.stop()
	
	# Determine valid targets based on action
	match selected_action:
		"Attack", "Skill":
			# Target enemy team
			var enemy_team = team_b if current_character in team_a.members else team_a
			potential_targets = enemy_team.get_alive_members()
		"Guard", "Item":
			# Target self or allies
			var ally_team = team_a if current_character in team_a.members else team_b
			potential_targets = ally_team.get_alive_members()
	
	if potential_targets.size() == 0:
		print("[BattleController] No valid targets!")
		change_state(BattleState.TURN_START)
		return
	
	target_index = 0
	_update_target_camera()

## ACTION_EXECUTION state - Execute the action
func _action_execution_state() -> void:
	print("[BattleController] Executing %s on %s" % [selected_action, selected_target.character_name])
	
	# Hide UI
	if battle_ui:
		battle_ui.hide_action_menu()
		battle_ui.hide_target_marker()
	
	# Execute action based on type
	match selected_action:
		"Attack":
			await _execute_attack()
		"Skill":
			await _execute_skill()
		"Guard":
			await _execute_guard()
		"Item":
			await _execute_item()
	
	action_finished.emit()
	change_state(BattleState.POST_ACTION)

## POST_ACTION state - Handle status effects
func _post_action_state() -> void:
	print("[BattleController] Post-action processing...")
	
	# Process status effects on all characters
	for character in turn_order:
		if character.is_alive():
			var effects = character.tick_status_effects()
			
			for effect in effects:
				print("[BattleController] %s suffers %s" % [character.character_name, effect.get("effect", "unknown")])
				
				# Focus camera on affected character
				var hurt_marker = character.get_camera_marker("HurtMarker")
				if hurt_marker:
					camera_rig.snap_to_marker(hurt_marker)
				
				await get_tree().create_timer(0.8).timeout
	
	change_state(BattleState.CHECK_VICTORY)

## CHECK_VICTORY state - Check if battle is over
func _check_victory_state() -> void:
	var team_a_alive = team_a.get_alive_members().size() > 0
	var team_b_alive = team_b.get_alive_members().size() > 0
	
	if not team_a_alive or not team_b_alive:
		change_state(BattleState.END_BATTLE)
	else:
		# Advance turn order
		current_turn_index += 1
		if current_turn_index >= turn_order.size():
			current_turn_index = 0
		
		change_state(BattleState.TURN_START)

## END_BATTLE state - Battle conclusion
func _end_battle_state() -> void:
	var winning_team: Team = null
	
	if team_a.get_alive_members().size() > 0:
		winning_team = team_a
	else:
		winning_team = team_b
	
	print("[BattleController] Battle ended! Winner: %s" % winning_team.team_name)
	
	# Focus on winning team
	var victory_marker = winning_team.get_team_marker("VictoryMarker")
	if victory_marker:
		camera_rig.snap_to_marker(victory_marker)
	
	# Play victory animations
	for character in winning_team.get_alive_members():
		character.play_animation("victory")
	
	battle_ended.emit(winning_team)
	
	await get_tree().create_timer(3.0).timeout
	print("[BattleController] Battle complete!")

## Build turn order based on speed
func build_turn_order() -> void:
	turn_order.clear()
	
	# Collect all alive characters
	for character in team_a.get_alive_members():
		turn_order.append(character)
	for character in team_b.get_alive_members():
		turn_order.append(character)
	
	# Sort by speed (descending)
	turn_order.sort_custom(func(a, b): return a.stats.spd > b.stats.spd)
	
	print("[BattleController] Turn order: %s" % [turn_order.map(func(c): return c.character_name)])

## Calculate damage
func calculate_damage(attacker: Character, target: Character) -> int:
	var base_damage = attacker.stats.atk
	var defense = target.stats.def
	
	# Simple formula: ATK - DEF/2, with random variance
	var damage = max(1, base_damage - int(defense / 2.0))
	damage += randi() % 5 # Random 0-4 bonus
	
	return damage

## Execute attack action
func _execute_attack() -> void:
	# Snap camera to attacker marker
	var attack_marker = current_character.get_camera_marker("AttackMarker")
	if attack_marker:
		camera_rig.snap_to_marker(attack_marker)
	
	# Play attack animation (e.g. "attack-kick-left")
	current_character.play_animation("attack-kick-left")
	await current_character.animation_finished
	
	# Snap camera to target hurt marker
	var hurt_marker = selected_target.get_camera_marker("HurtMarker")
	if hurt_marker:
		camera_rig.snap_to_marker(hurt_marker)
	
	# Delay 0.5s before taking action logic
	await get_tree().create_timer(0.5).timeout
	
	# Calculate damage, apply it, and play hurt animation
	var damage = calculate_damage(current_character, selected_target)
	selected_target.take_damage(damage)
	
	print("[BattleController] %s attacks %s for %d damage!" % [
		current_character.character_name,
		selected_target.character_name,
		damage
	])
	
	damage_applied.emit(selected_target, damage)
	
	await get_tree().create_timer(0.8).timeout

## Execute skill action (placeholder)
func _execute_skill() -> void:
	print("[BattleController] Skill executed (placeholder)")
	await _execute_attack() # Use attack as placeholder

## Execute guard action
func _execute_guard() -> void:
	print("[BattleController] %s guards!" % current_character.character_name)
	# Could boost defense temporarily
	await get_tree().create_timer(0.5).timeout

## Execute item action (placeholder)
func _execute_item() -> void:
	print("[BattleController] Item used (placeholder)")
	await get_tree().create_timer(0.5).timeout

## AI turn (simple random attack)
func _ai_turn() -> void:
	await get_tree().create_timer(0.5).timeout
	
	selected_action = "Attack"
	var enemy_team = team_a if current_character in team_b.members else team_b
	var targets = enemy_team.get_alive_members()
	
	if targets.size() > 0:
		selected_target = targets[randi() % targets.size()]
		change_state(BattleState.ACTION_EXECUTION)
	else:
		change_state(BattleState.CHECK_VICTORY)

## Cycle through targets
func cycle_target(direction: int) -> void:
	target_index = (target_index + direction) % potential_targets.size()
	if target_index < 0:
		target_index = potential_targets.size() - 1
	
	_update_target_camera()

## Update camera for current target
func _update_target_camera() -> void:
	if target_index >= 0 and target_index < potential_targets.size():
		var target = potential_targets[target_index]
		
		# Persona/SMT Style Target Selection
		# Position camera behind the CURRENT character slightly right and up
		var cam_offset = Vector3(1.5, 2.5, 3.5) # slightly to the right (x>0), up (y>0), behind (z>0)
		var cam_pos = current_character.global_transform.translated_local(cam_offset).origin
		
		var target_look_pos = target.global_position + Vector3(0, 1.2, 0)
		
		# Calculate transform looking at the target from behind the character
		var dir = (target_look_pos - cam_pos).normalized()
		var target_basis = Basis.looking_at(dir, Vector3.UP)
		var new_transform = Transform3D(target_basis, cam_pos)
		
		# Always tween for targeting selection, spinning is fixed via quaternion
		camera_rig.move_to_transform(new_transform, 0.4)
		
		if battle_ui:
			battle_ui.show_target_marker(target)

## Confirm target selection
func confirm_target() -> void:
	if target_index >= 0 and target_index < potential_targets.size():
		selected_target = potential_targets[target_index]
		change_state(BattleState.ACTION_EXECUTION)

## Handle action selection from UI
func _on_action_selected(action_name: String) -> void:
	# idle_timer.stop()
	selected_action = action_name
	
	match action_name:
		"Attack", "Skill":
			change_state(BattleState.TARGET_SELECTION)
		"Guard":
			selected_target = current_character
			change_state(BattleState.ACTION_EXECUTION)
		"Item":
			change_state(BattleState.TARGET_SELECTION)

## Handle target confirmation from UI
func _on_target_confirmed(target: Character) -> void:
	selected_target = target
	change_state(BattleState.ACTION_EXECUTION)

## Handle target cycling from UI
func _on_target_cycled(direction: int) -> void:
	cycle_target(direction)

## Handle team defeat
func _on_team_defeated(team: Team) -> void:
	print("[BattleController] Team %s defeated!" % team.team_name)

## Handle idle timer timeout
func _on_idle_timer_timeout() -> void:
	# Return camera to wide view
	var wide_marker = team_a.get_team_marker("WideMarker")
	if wide_marker:
		camera_rig.snap_to_marker(wide_marker)

## Create test teams (placeholder)
func _create_test_teams() -> void:
	# Create Team A characters
	for i in range(4):
		var char_scene = load("res://Scenes/Character.tscn")
		var character = char_scene.instantiate() as Character
		
		var stats = Stats.new()
		stats.max_hp = 100
		stats.hp = 100
		stats.atk = 15 + i * 2
		stats.def = 8 + i
		stats.spd = 10 - i
		
		character.initialize(stats, "Hero_%d" % (i + 1), true)
		character.set_team_color(true) # Blue for player team
		team_a.add_member(character, i)
	
	# Create Team B characters
	for i in range(4):
		var char_scene = load("res://Scenes/Character.tscn")
		var character = char_scene.instantiate() as Character
		
		var stats = Stats.new()
		stats.max_hp = 80
		stats.hp = 80
		stats.atk = 12 + i * 2
		stats.def = 6 + i
		stats.spd = 8 - i
		
		character.initialize(stats, "Enemy_%d" % (i + 1), false)
		character.set_team_color(false) # Red for enemy team
		team_b.add_member(character, i)
