extends HBoxContainer
## One button per thing you can build. Keys 1-9 pick them too.

@export var map : IslandMap
@export var pointer : Pointer
@export var button_scene : PackedScene
@export var items : Array[PlaceableData] = []   # in bar order


func _ready() -> void:
	for item in items:
		var button : BuildButton = button_scene.instantiate()
		button.setup(item, map, get_child_count() + 1)
		button.pressed.connect(func() -> void: pointer.selected = item)
		add_child(button)

func _unhandled_key_input(event: InputEvent) -> void:
	var index : int = event.keycode - KEY_1
	if event.is_pressed() and index >= 0 and index < items.size():
		get_child(index).button_pressed = true
		pointer.selected = items[index]
