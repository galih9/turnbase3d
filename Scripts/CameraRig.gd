extends Node3D
class_name CameraRig

## Camera controller with smooth transitions
## Moves camera to markers using Tween interpolation

signal transition_completed

@onready var camera: Camera3D = $Camera3D

@export var transition_speed: float = 2.0

var current_tween: Tween = null

## Move camera to a marker's transform
func move_to_marker(target_marker: Marker3D, duration: float = 1.0) -> void:
	if not target_marker:
		push_warning("CameraRig: target_marker is null")
		return
	
	move_to_transform(target_marker.global_transform, duration)

## Move camera to a specific transform
func move_to_transform(target_transform: Transform3D, duration: float = 1.0) -> void:
	# Cancel existing tween
	if current_tween:
		current_tween.kill()
	
	# Create new tween
	current_tween = create_tween()
	current_tween.set_parallel(true)
	current_tween.set_ease(Tween.EASE_IN_OUT)
	current_tween.set_trans(Tween.TRANS_CUBIC)
	
	# Animate position and rotation
	# Use quaternion interpolation to avoid 360 degree spinning issues
	current_tween.tween_property(self, "global_position", target_transform.origin, duration)
	current_tween.tween_property(self, "quaternion", target_transform.basis.get_rotation_quaternion(), duration)
	
	# Wait for completion
	await current_tween.finished
	transition_completed.emit()

## Snap camera to a marker's transform
func snap_to_marker(target_marker: Marker3D) -> void:
	if not target_marker:
		push_warning("CameraRig: target_marker is null")
		return
	
	snap_to_transform(target_marker.global_transform)

## Snap camera to a specific transform
func snap_to_transform(target_transform: Transform3D) -> void:
	if current_tween:
		current_tween.kill()
		current_tween = null
	
	global_transform = target_transform
	transition_completed.emit()

## Look at a specific position smoothly
func look_at_smooth(target_pos: Vector3, duration: float = 0.5) -> void:
	# Calculate target rotation
	var current_pos = global_position
	var direction = (target_pos - current_pos).normalized()
	
	if direction.length() < 0.001:
		return
	
	var target_basis = Basis.looking_at(direction, Vector3.UP)
	var target_quat = target_basis.get_rotation_quaternion()
	
	# Cancel existing tween
	if current_tween:
		current_tween.kill()
	
	# Create new tween
	current_tween = create_tween()
	current_tween.set_ease(Tween.EASE_IN_OUT)
	current_tween.set_trans(Tween.TRANS_CUBIC)
	
	current_tween.tween_property(self, "quaternion", target_quat, duration)
	
	await current_tween.finished
	transition_completed.emit()
