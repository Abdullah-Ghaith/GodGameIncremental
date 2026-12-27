class_name Income
extends Timer
## Pays out once per tick. Works the total out only when the map changes.

signal changed

@export var map : IslandMap

var per_second := 0


func _ready() -> void:
	map.changed.connect(_recount)
	timeout.connect(_pay)

func _recount() -> void:
	per_second = Rules.total_income(map)
	changed.emit()

func _pay() -> void:
	Wallet.add(per_second)
