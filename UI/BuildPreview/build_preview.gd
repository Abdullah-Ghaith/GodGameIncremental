extends Node2D
## Shows what the selected thing would do here, before you pay for it.

const GOOD := Color(0.75, 1.0, 0.6)
const BAD := Color(1.0, 0.45, 0.4)
const GHOST_ALPHA := 0.6
const LAND_ALPHA := 0.35

@export var map : IslandMap
@export var pointer : Pointer
@export var grid : TileMapLayer

@onready var _ghost : Sprite2D = $Ghost
@onready var _label : Label = $Label


func _ready() -> void:
	pointer.moved.connect(_refresh)
	map.changed.connect(_refresh)

func _refresh() -> void:
	visible = pointer.selected != null
	if not visible:
		return
	var data := pointer.selected
	var problem := Rules.problem(map, data, pointer.cell)
	position = grid.map_to_local(pointer.cell)
	_ghost.texture = data.icon
	_ghost.modulate = Color(Color.WHITE if problem == "" else BAD, GHOST_ALPHA)
	_label.text = problem if problem else _promise(data)
	_label.modulate = GOOD if problem == "" else BAD
	queue_redraw()

func _promise(data: PlaceableData) -> String:
	if data.is_land():
		return "+%d land" % Rules.new_land(map, data, pointer.cell).size()
	if Rules.merge_group(map, data, pointer.cell):
		return "Becomes a %s!" % data.merges_into.title
	return "%+d per second" % Rules.gain(map, data, pointer.cell)

func _draw() -> void:
	var data := pointer.selected
	if data == null or data.is_land() or Rules.problem(map, data, pointer.cell):
		return
	_draw_land(data)
	_draw_bonuses(data)

## The land it would use.
func _draw_land(data: PlaceableData) -> void:
	var group := Rules.merge_group(map, data, pointer.cell)
	var result := data if group.is_empty() else data.merges_into
	var size := Vector2(grid.tile_set.tile_size)
	for cell : Vector2i in Rules.land_claims(map, result, pointer.cell, group):
		var corner := grid.map_to_local(cell) - position - size / 2.0
		draw_rect(Rect2(corner, size).grow(-1.0), Color(GOOD, LAND_ALPHA))

## A line to every neighbour that helps or hurts it.
func _draw_bonuses(data: PlaceableData) -> void:
	for bonus in data.bonuses:
		for other in Rules.matches(map, bonus, pointer.cell):
			var to := grid.map_to_local(other) - position
			draw_line(Vector2.ZERO, to, GOOD if bonus.amount > 0 else BAD, 1.0)
