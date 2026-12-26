class_name Builder
extends Node
## Builds things and undoes them. The only script that changes the map.

signal merged(cell: Vector2i)

@export var map : IslandMap
@export var sprouts : Array[Sprout] = []   # what can appear on new land

var _undo : Array[Dictionary] = []


func build(data: PlaceableData, cell: Vector2i) -> bool:
	var cost := Rules.price(map, data)
	if Rules.problem(map, data, cell) or not Wallet.can_afford(cost):
		return false

	# 1. Remember how it was, then pay.
	var state := map.save_state()
	state.cost = cost
	_undo.append(state)
	Wallet.spend(cost)
	map.built[data.id] = map.built.get(data.id, 0) + 1

	# 2. Change the map.
	if data.is_land():
		var cells := Rules.new_land(map, data, cell)
		map.add_land(cells)
		_sprout(cells)
	else:
		map.placed[cell] = data
		_merge(data, cell)

	# 3. Tell everyone once, when it's all finished.
	map.changed.emit()
	return true

func undo() -> void:
	if _undo.is_empty():
		return
	var state : Dictionary = _undo.pop_back()
	Wallet.add(state.cost)
	map.load_state(state)

func _sprout(cells: Array[Vector2i]) -> void:
	for cell in cells:
		for sprout in sprouts:
			if not map.placed.has(cell) and randf() < sprout.chance:
				map.placed[cell] = sprout.data

func _merge(data: PlaceableData, cell: Vector2i) -> void:
	var group := Rules.merge_group(map, data, cell)
	if group.is_empty():
		return
	for member in group:
		map.placed.erase(member)
	map.placed[cell] = data.merges_into
	merged.emit(cell)
	_merge(data.merges_into, cell)   # towns could merge into cities one day
