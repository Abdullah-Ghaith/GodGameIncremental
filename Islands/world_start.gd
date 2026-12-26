extends Node
## Sets up a new game: the first island, and ore veins out at sea.

@export var map : IslandMap
@export var ore : PlaceableData
@export var start_shards := 60
@export var start_radius := 2.3     # size of the first island, in cells
@export var ore_count := 220
@export var ore_min_distance := 4   # cells from the centre


func _ready() -> void:
	map.add_land(map.cells_in_circle(Vector2i.ZERO, start_radius))
	for i in ore_count:
		var limit := IslandMap.EXTENT - 1
		var cell := Vector2i(randi_range(-limit, limit), randi_range(-limit, limit))
		if cell.length() >= ore_min_distance:
			map.placed[cell] = ore
	Wallet.add(start_shards)
	map.changed.emit()
