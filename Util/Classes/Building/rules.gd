class_name Rules
## Answers questions about the map. Never changes it.

const LAND_REACH := 4      # how far from the coast new land can appear
const LONGEST_REACH := 2   # raise this if any bonus reaches further
const CLAIM_REACH := 2     # how far from a building the land it uses can be


static func price(map: IslandMap, data: PlaceableData) -> int:
	return roundi(data.cost * pow(data.cost_growth, map.built.get(data.id, 0)))

## Why this can't go here, or "" if it can.
static func problem(map: IslandMap, data: PlaceableData, cell: Vector2i) -> String:
	if data.is_land():
		if new_land(map, data, cell).is_empty():
			return "Already land"
		if not map.cells_around(cell, LAND_REACH).any(map.has_land):
			return "Too far from land"
		return ""
	if not map.has_land(cell):
		return "Needs land"
	if map.placed.has(cell) and not map.placed[cell].can_build_over:
		return "Something is here"
	if data.needs_tag:
		var sources := map.cells_around(cell, 1).filter(map.has_tag.bind(data.needs_tag))
		if sources.is_empty():
			return "Must be next to %s" % data.needs_tag
		if sources.any(is_used_up.bind(map)):
			return "This %s is fully used" % data.needs_tag
	var neighbours := touching(map, data, cell)
	if map.claimed.has(cell) and map.claimed[cell] not in neighbours:
		return "Another building uses this land"
	if merge_group(map, data, cell):
		return ""   # merging always fits, it frees land up
	var short := data.land_used * neighbours.size() - land_claims(map, data, cell).size()
	if short > 0:
		return "Needs %d more free land here" % short
	return ""

static func new_land(map: IslandMap, data: PlaceableData, cell: Vector2i) -> Array[Vector2i]:
	return map.cells_in_circle(cell, data.land_radius).filter(
		func(c: Vector2i) -> bool: return not map.land.has(c))

## Who would use which land if this stood here: land cell -> building cell.
## Touching ones that can merge share theirs out again. Land used by "leaving" counts as free.
static func land_claims(map: IslandMap, data: PlaceableData, cell: Vector2i,
		leaving: Array[Vector2i] = []) -> Dictionary:
	var claims := {}
	var users := touching(map, data, cell)
	for user in users:
		claims[user] = user
	for user in users:
		var free := map.cells_around(user, CLAIM_REACH).filter(func(c: Vector2i) -> bool:
			return not claims.has(c) and _is_free(map, c, map.land[cell], users + leaving))
		free.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return user.distance_squared_to(a) < user.distance_squared_to(b))
		for c in free.slice(0, data.land_used - 1):   # its own cell is the first
			claims[c] = user
	return claims

static func _is_free(map: IslandMap, cell: Vector2i, mass: Landmass, ours: Array[Vector2i]) -> bool:
	if map.land.get(cell) != mass:
		return false
	if map.claimed.has(cell) and map.claimed[cell] not in ours:
		return false
	return not map.placed.has(cell) or map.placed[cell].can_build_over or cell in ours

## Is the ore (or whatever it is) here already shared by as many as it allows?
static func is_used_up(cell: Vector2i, map: IslandMap) -> bool:
	var source : PlaceableData = map.placed[cell]
	if source.max_users == 0:
		return false
	var users := map.cells_around(cell, 1).filter(
		func(c: Vector2i) -> bool: return map.placed.has(c) and map.placed[c].needs_tag in source.tags)
	return users.size() >= source.max_users

## The cells that give this bonus to something standing on this cell.
static func matches(map: IslandMap, bonus: TagBonus, cell: Vector2i) -> Array[Vector2i]:
	if bonus.reach == 0:
		return [cell] if map.ground_tag(cell) == bonus.tag else []
	return map.cells_around(cell, bonus.reach).filter(
		func(c: Vector2i) -> bool: return c != cell and map.has_tag(c, bonus.tag))

static func income(map: IslandMap, cell: Vector2i) -> int:
	var data : PlaceableData = map.placed[cell]
	var total := data.income
	for bonus in data.bonuses:
		total += bonus.amount * matches(map, bonus, cell).size()
	return maxi(total, 0)

static func total_income(map: IslandMap) -> int:
	return _income_of(map, map.placed.keys())

static func _income_of(map: IslandMap, cells: Array) -> int:
	var total := 0
	for cell : Vector2i in cells:
		if map.placed.has(cell):
			total += income(map, cell)
	return total

## How much total income changes if this is built here, neighbours included.
static func gain(map: IslandMap, data: PlaceableData, cell: Vector2i) -> int:
	var nearby := map.cells_around(cell, LONGEST_REACH)
	var before := _income_of(map, nearby)
	var old = map.placed.get(cell)
	map.placed[cell] = data
	var after := _income_of(map, nearby)
	if old:
		map.placed[cell] = old
	else:
		map.placed.erase(cell)
	return after - before

## Everything of the same kind joined to this cell, plus the cell itself.
## Only the cell for things that never merge.
static func touching(map: IslandMap, data: PlaceableData, cell: Vector2i) -> Array[Vector2i]:
	var group : Array[Vector2i] = [cell]
	if data.merges_into:
		for member in group:   # grows while we loop over it
			for c in map.cells_around(member, 1):
				if map.placed.get(c) == data and c not in group:
					group.append(c)
	return group

## The touching ones that would merge if this stood here. Empty if too few.
static func merge_group(map: IslandMap, data: PlaceableData, cell: Vector2i) -> Array[Vector2i]:
	var group := touching(map, data, cell)
	if data.merges_into == null or group.size() < data.merge_count:
		group.clear()
	return group
