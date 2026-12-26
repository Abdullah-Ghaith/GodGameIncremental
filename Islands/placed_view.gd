extends TileMapLayer
## Shows everything on the map as sprites, and pops new ones in.

@export var map : IslandMap
@export var pop_time := 0.35

var _sprites := {}   # cell -> Sprite2D


func _ready() -> void:
	map.changed.connect(_refresh)

func _refresh() -> void:
	for cell : Vector2i in _sprites.keys():
		if not map.placed.has(cell) or _sprites[cell].texture != map.placed[cell].icon:
			_sprites[cell].queue_free()
			_sprites.erase(cell)
	for cell : Vector2i in map.placed:
		if not _sprites.has(cell):
			_sprites[cell] = _add_sprite(cell)

func _add_sprite(cell: Vector2i) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = map.placed[cell].icon
	sprite.position = map_to_local(cell)
	sprite.scale = Vector2.ZERO
	add_child(sprite)
	sprite.create_tween().tween_property(sprite, "scale", Vector2.ONE, pop_time) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return sprite
