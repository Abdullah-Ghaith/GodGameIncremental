extends ColorRect
## Feeds the sea shader: where the land is, where the camera is, and ripples.

@export var map : IslandMap
@export var builder : Builder
@export var grid : TileMapLayer
@export var rise_speed := 3.0    # how fast new land surfaces
@export var ripple_time := 1.6   # seconds

const SIZE := IslandMap.EXTENT * 2

var _heights := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_R8)
var _texture := ImageTexture.create_from_image(_heights)
var _rising := {}   # cell -> height, only cells that are still moving
var _shown := {}    # cells the shader already knows are land


func _ready() -> void:
	material.set_shader_parameter("land_map", _texture)
	map.changed.connect(_find_changes)
	builder.merged.connect(_ripple)

func _process(delta: float) -> void:
	var view := get_viewport_rect().size
	material.set_shader_parameter("view_size", view)
	material.set_shader_parameter("camera", get_viewport().get_camera_2d().get_screen_center_position() - view / 2.0)
	if _rising.is_empty():
		return
	for cell : Vector2i in _rising.keys():
		var target := 1.0 if map.land.has(cell) else 0.0
		_rising[cell] = move_toward(_rising[cell], target, rise_speed * delta)
		_heights.set_pixelv(cell + Vector2i.ONE * IslandMap.EXTENT, Color(_rising[cell], 0, 0))
		if _rising[cell] == target:
			_rising.erase(cell)
	_texture.update(_heights)

func _find_changes() -> void:
	for cell : Vector2i in map.land:
		if not _shown.has(cell):
			_shown[cell] = true
			_rising.get_or_add(cell, 0.0)
	for cell : Vector2i in _shown.keys():
		if not map.land.has(cell):   # undone
			_shown.erase(cell)
			_rising.get_or_add(cell, 1.0)

func _ripple(cell: Vector2i) -> void:
	material.set_shader_parameter("ripple_at", grid.map_to_local(cell))
	create_tween().tween_method(_set_ripple, 0.0, 1.0, ripple_time)

func _set_ripple(progress: float) -> void:
	material.set_shader_parameter("ripple", progress)
