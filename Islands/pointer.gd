class_name Pointer
extends Node2D
## Turns the mouse into building. Hold the button to keep placing.

signal moved   # new cell, or something else selected

@export var builder : Builder
@export var grid : TileMapLayer   # only used to turn positions into cells

var selected : PlaceableData:
	set(value):
		selected = value
		moved.emit()
var cell := Vector2i.ZERO

var _holding := false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("undo"):
		builder.undo()
	elif event.is_action("place"):
		_holding = event.is_pressed()
		_place()

func _process(_delta: float) -> void:
	# Checked every frame because the camera can move under a still mouse.
	var now := grid.local_to_map(grid.get_local_mouse_position())
	if now != cell:
		cell = now
		moved.emit()
		_place()

func _place() -> void:
	if _holding and selected:
		builder.build(selected, cell)
