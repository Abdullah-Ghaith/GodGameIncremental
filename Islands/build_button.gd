class_name BuildButton
extends Button
## Shows the price, and glows when you can afford it.

const AFFORD := Color.WHITE
const TOO_DEAR := Color(1, 1, 1, 0.45)

var _data : PlaceableData
var _map : IslandMap


func setup(data: PlaceableData, map: IslandMap, number: int) -> void:
	_data = data
	_map = map
	icon = data.icon
	tooltip_text = "%d. %s\n%s" % [number, data.title, data.description]
	map.changed.connect(_refresh)
	Wallet.shards_changed.connect(_refresh.unbind(1))
	_refresh()

func _refresh() -> void:
	var cost := Rules.price(_map, _data)
	text = str(cost)
	modulate = AFFORD if Wallet.can_afford(cost) else TOO_DEAR
