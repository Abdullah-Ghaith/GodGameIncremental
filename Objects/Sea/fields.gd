extends Node
## Tells the sea shader which land is in use, by what, so it can draw fields there.

const SIZE := IslandMap.EXTENT * 2
const OWNER_SHADES := 255   # neighbours need different numbers to get a hedge between them

@export var map : IslandMap
@export var canvas : CanvasItem   # the one with the sea shader

var _image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
var _texture := ImageTexture.create_from_image(_image)


func _ready() -> void:
	canvas.material.set_shader_parameter("field_map", _texture)
	map.changed.connect(_refresh)

func _refresh() -> void:
	_image.fill(Color.TRANSPARENT)
	for cell : Vector2i in map.claimed:
		var owner_cell : Vector2i = map.claimed[cell]
		var color : Color = map.placed[owner_cell].ground
		color.a8 = 1 + absi(owner_cell.x * 7 + owner_cell.y * 31) % OWNER_SHADES
		_image.set_pixelv(cell + Vector2i.ONE * IslandMap.EXTENT, color)
	_texture.update(_image)
