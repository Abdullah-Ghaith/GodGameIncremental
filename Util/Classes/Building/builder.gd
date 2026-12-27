class_name Builder
extends Node
## Builds one thing: checks it, pays for it, and has the nodes below it do the rest in order.

@export var map : IslandMap

@onready var _history : History = $History
@onready var _sprouter : Sprouter = $Sprouter
@onready var _merger : Merger = $Merger


func build(data: PlaceableData, cell: Vector2i) -> bool:
	var cost := Rules.price(map, data)
	if Rules.problem(map, data, cell) or not Wallet.can_afford(cost):
		return false

	# 1. Remember how it was, then pay.
	_history.remember(cost)
	Wallet.spend(cost)
	map.built[data.id] = map.built.get(data.id, 0) + 1

	# 2. Change the map.
	if data.is_land():
		var cells := Rules.new_land(map, data, cell)
		map.add_land(cells)
		_sprouter.sprout(cells)
	else:
		_merger.place(data, cell)

	# 3. Tell everyone once, when it's all finished.
	map.changed.emit()
	return true
