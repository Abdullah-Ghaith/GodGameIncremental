extends Camera2D
## Move with WASD, or drag with the right mouse button.

@export var speed := 220.0   # pixels per second


func _process(delta: float) -> void:
	position += Input.get_vector("left", "right", "up", "down") * speed * delta

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		position -= event.relative
