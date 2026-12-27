class_name PlaceableData
extends Resource
## One thing that can exist on the map: land, a building, a forest, an ore vein.
## New content is a new file of this type, not new code.

@export var id : StringName          # never change this once saves exist
@export var title := ""
@export_multiline var description := ""
@export var icon : Texture2D
@export var tags : Array[StringName] = []

@export_group("Price")
@export var cost := 10
@export var cost_growth := 1.07      # each one built makes the next this much dearer

@export_group("Earning")
@export var income := 0              # shards per second
@export var bonuses : Array[TagBonus] = []

@export_group("Placing")
@export var land_radius := 0.0       # above 0 = this is land, and this is its size
@export var land_used := 0           # how many cells of land around it it uses
@export var ground := Color.TRANSPARENT   # what the land it uses looks like
@export var needs_tag : StringName   # must be next to something with this tag
@export var max_users := 0           # how many buildings that need this can share it. 0 = any number
@export var can_build_over := false  # e.g. forests

@export_group("Merging")
@export var merges_into : PlaceableData
@export var merge_count := 3         # how many touching ones it takes


func is_land() -> bool:
	return land_radius > 0.0
