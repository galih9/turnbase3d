extends CanvasLayer

signal resume_requested
signal restart_requested
signal exit_requested

@onready var resume_button: Button = $Panel/VBoxContainer/ResumeButton
@onready var restart_button: Button = $Panel/VBoxContainer/RestartButton
@onready var exit_button: Button = $Panel/VBoxContainer/ExitButton

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # Process even when paused
	
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	
	hide_menu()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if visible:
			_on_resume_pressed()
		else:
			show_menu()
		get_viewport().set_input_as_handled()

func show_menu() -> void:
	visible = true
	get_tree().paused = true
	resume_button.grab_focus()

func hide_menu() -> void:
	visible = false
	get_tree().paused = false

func _on_resume_pressed() -> void:
	hide_menu()
	resume_requested.emit()

func _on_restart_pressed() -> void:
	hide_menu()
	restart_requested.emit()
	get_tree().reload_current_scene()

func _on_exit_pressed() -> void:
	hide_menu()
	exit_requested.emit()
	get_tree().quit()
