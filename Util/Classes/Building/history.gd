class_name History
extends Node
## Remembers the map before each build. Ctrl+Z goes back one and refunds it.

const MAX_STEPS := 50

@export var map : IslandMap

var _states : Array[Dictionary] = []


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("undo"):
		undo()

func remember(cost: int) -> void:
	var state := map.save_state()
	state.cost = cost
	_states.append(state)
	if _states.size() > MAX_STEPS:
		_states.pop_front()

func undo() -> void:
	if _states.is_empty():
		return
	var state : Dictionary = _states.pop_back()
	Wallet.add(state.cost)
	map.load_state(state)
