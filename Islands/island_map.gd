class_name IslandMap
extends Node
## What is where. Only holds the facts; Rules reads them and Builder changes them.

signal changed

const EXTENT := 64             # the sea runs from -EXTENT to EXTENT in both directions
const CONTINENT_SIZE := 60     # cells of joined land that count as a continent
const SIDES : Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

var land := {}                 # cell -> &"island" or &"continent"
var placed := {}               # cell -> PlaceableData
var built := {}                # id -> how many were bought, sets the price


func in_bounds(cell: Vector2i) -> bool:
	return maxi(absi(cell.x), absi(cell.y)) < EXTENT

## Every cell within reach, as a square. Reach 1 = the 8 around it, plus itself.
func cells_around(cell: Vector2i, reach: int) -> Array[Vector2i]:
	var cells : Array[Vector2i] = []
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			cells.append(cell + Vector2i(x, y))
	return cells

## Every cell in a round patch.
func cells_in_circle(cell: Vector2i, radius: float) -> Array[Vector2i]:
	return cells_around(cell, ceili(radius)).filter(
		func(c: Vector2i) -> bool: return Vector2(c - cell).length() <= radius and in_bounds(c))

func has_land(cell: Vector2i) -> bool:
	return land.has(cell)

func has_tag(cell: Vector2i, tag: StringName) -> bool:
	return placed.has(cell) and tag in placed[cell].tags

## Adds land, then works out again which land is joined up.
func add_land(cells: Array[Vector2i]) -> void:
	for cell in cells:
		land[cell] = &""
	var seen := {}
	for start : Vector2i in land:
		if seen.has(start):
			continue
		var mass : Array[Vector2i] = [start]
		seen[start] = true
		for cell in mass:      # grows while we loop over it
			for side in SIDES:
				if land.has(cell + side) and not seen.has(cell + side):
					seen[cell + side] = true
					mass.append(cell + side)
		var tag := &"continent" if mass.size() >= CONTINENT_SIZE else &"island"
		for cell in mass:
			land[cell] = tag

func save_state() -> Dictionary:
	return { land = land.duplicate(), placed = placed.duplicate(), built = built.duplicate() }

func load_state(state: Dictionary) -> void:
	land = state.land
	placed = state.placed
	built = state.built
	changed.emit()
