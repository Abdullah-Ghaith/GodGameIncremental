class_name IslandMap
extends Node
## What is where. Only holds the facts; Rules reads them and Builder changes them.

signal changed

const EXTENT := 64             # the sea runs from -EXTENT to EXTENT in both directions
const SIDES : Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

var land := {}                 # cell -> the Landmass it belongs to
var placed := {}               # cell -> PlaceableData
var built := {}                # id -> how many were bought, sets the price
var claimed := {}              # land cell -> the building cell that uses it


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

## &"island", &"continent", or nothing at sea.
func ground_tag(cell: Vector2i) -> StringName:
	return land[cell].tag() if land.has(cell) else &""

## Adds land, then works out again which land is joined up.
func add_land(cells: Array[Vector2i]) -> void:
	for cell in cells:
		land[cell] = null
	var seen := {}
	for start : Vector2i in land:
		if seen.has(start):
			continue
		var mass := Landmass.new()
		mass.cells.append(start)
		seen[start] = true
		for cell in mass.cells:      # grows while we loop over it
			land[cell] = mass
			for side in SIDES:
				if land.has(cell + side) and not seen.has(cell + side):
					seen[cell + side] = true
					mass.cells.append(cell + side)

## These buildings stop using their land.
func release(owners: Array[Vector2i]) -> void:
	for cell : Vector2i in claimed.keys():
		if claimed[cell] in owners:
			claimed.erase(cell)

func save_state() -> Dictionary:
	return { land = land.duplicate(), placed = placed.duplicate(), built = built.duplicate(),
		claimed = claimed.duplicate() }

func load_state(state: Dictionary) -> void:
	land = state.land
	placed = state.placed
	built = state.built
	claimed = state.claimed
	changed.emit()
