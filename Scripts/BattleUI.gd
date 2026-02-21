extends CanvasLayer

## Battle UI controller
## Handles action menu and target selection display

signal action_selected(action_name: String)
signal target_confirmed(target: Character)
signal target_cycled(direction: int)

# UI Elements
@onready var action_menu: VBoxContainer = $ActionMenu
@onready var attack_button: Button = $ActionMenu/AttackButton
@onready var skill_button: Button = $ActionMenu/SkillButton
@onready var guard_button: Button = $ActionMenu/GuardButton
@onready var item_button: Button = $ActionMenu/ItemButton

@onready var target_marker_3d: Node3D = $TargetMarker3D
@onready var info_label: Label = $InfoLabel
@onready var turn_announcer: Label = $TurnAnnouncerLabel if has_node("TurnAnnouncerLabel") else null

var current_character: Character = null

func _ready() -> void:
	# Connect button signals
	attack_button.pressed.connect(_on_attack_pressed)
	skill_button.pressed.connect(_on_skill_pressed)
	guard_button.pressed.connect(_on_guard_pressed)
	item_button.pressed.connect(_on_item_pressed)
	
	# Hide UI initially
	hide_action_menu()
	hide_target_marker()

## Show action menu for character
func show_action_menu(character: Character) -> void:
	current_character = character
	action_menu.visible = true
	attack_button.grab_focus()
	
	# Update info label
	if info_label:
		info_label.text = "%s's Turn" % character.character_name

## Hide action menu
func hide_action_menu() -> void:
	action_menu.visible = false
	
	if info_label:
		info_label.text = ""

## Show target marker on character
func show_target_marker(target: Character) -> void:
	if target_marker_3d:
		target_marker_3d.visible = true
		target_marker_3d.global_position = target.global_position + Vector3(0, 3, 0)

## Hide target marker
func hide_target_marker() -> void:
	if target_marker_3d:
		target_marker_3d.visible = false

## Button handlers
func _on_attack_pressed() -> void:
	action_selected.emit("Attack")

func _on_skill_pressed() -> void:
	action_selected.emit("Skill")

func _on_guard_pressed() -> void:
	action_selected.emit("Guard")

func _on_item_pressed() -> void:
	action_selected.emit("Item")

## Announce whose turn it is using the TurnAnnouncerLabel
func announce_turn(is_player: bool) -> void:
	if not turn_announcer:
		return
		
	if is_player:
		turn_announcer.text = "Player's Turn"
		turn_announcer.modulate = Color(0.2, 0.6, 1.0) # Blue
	else:
		turn_announcer.text = "Enemy's Turn"
		turn_announcer.modulate = Color(1.0, 0.2, 0.2) # Red
		
	turn_announcer.visible = true
	turn_announcer.scale = Vector2(0.3, 0.3)
	turn_announcer.pivot_offset = turn_announcer.size / 2
	
	var tween = create_tween()
	tween.tween_property(turn_announcer, "scale", Vector2(1.2, 1.2), 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(1.0)
	tween.tween_property(turn_announcer, "modulate:a", 0.0, 0.3)
	
	await tween.finished
	turn_announcer.visible = false
	turn_announcer.modulate.a = 1.0 # Reset alpha
