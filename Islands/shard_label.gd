extends Label
## "120 shards   +8/s"

@export var income : Income


func _ready() -> void:
	income.changed.connect(_refresh)
	Wallet.shards_changed.connect(_refresh.unbind(1))
	_refresh()

func _refresh() -> void:
	text = "%d shards   +%d/s" % [Wallet.shards, income.per_second]
