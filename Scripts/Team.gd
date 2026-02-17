extends Node3D
class_name Team

## Team manager for battle system
## Manages team members, slots, and team-wide operations

signal team_defeated
signal member_defeated(member: Character)

# Properties
@export var team_name: String = "Team"
@export var is_player_team: bool = false

# Team members array
var members: Array[Character] = []

# Slot references
@onready var slots: Array[Marker3D] = [
	$Slot0 as Marker3D,
	$Slot1 as Marker3D,
	$Slot2 as Marker3D,
	$Slot3 as Marker3D
]

@onready var team_camera_markers: Node3D = $TeamCameraMarkers

func _ready() -> void:
	# Initialize empty members array
	members.resize(4)

## Add a character to a specific slot
func add_member(character: Character, slot: int) -> void:
	if slot < 0 or slot >= slots.size():
		push_error("Invalid slot: %d" % slot)
		return
	
	# Add character to scene
	add_child(character)
	
	# Position at slot
	character.global_position = get_slot_position(slot)
	
	# Store reference
	members[slot] = character
	
	# Connect signals
	character.defeated.connect(_on_member_defeated.bind(character))

## Get all alive members
func get_alive_members() -> Array[Character]:
	var alive: Array[Character] = []
	for member in members:
		if member and member.is_alive():
			alive.append(member)
	return alive

## Get slot world position
func get_slot_position(slot: int) -> Vector3:
	if slot < 0 or slot >= slots.size():
		push_error("Invalid slot: %d" % slot)
		return Vector3.ZERO
	
	return slots[slot].global_position

## Get team camera marker
func get_team_marker(marker_name: String) -> Marker3D:
	var marker_path = "TeamCameraMarkers/" + marker_name
	if has_node(marker_path):
		return get_node(marker_path) as Marker3D
	else:
		push_warning("Team '%s' missing camera marker: %s" % [team_name, marker_name])
		return null

## Check if entire team is defeated
func check_team_defeated() -> bool:
	var alive_count = get_alive_members().size()
	
	if alive_count == 0:
		team_defeated.emit()
		return true
	
	return false

## Get first alive member
func get_first_alive_member() -> Character:
	var alive = get_alive_members()
	return alive[0] if alive.size() > 0 else null

## Handle member defeat
func _on_member_defeated(member: Character) -> void:
	member_defeated.emit(member)
	check_team_defeated()
