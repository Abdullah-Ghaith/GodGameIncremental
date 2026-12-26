class_name Sprout
extends Resource
## Something that can appear by itself on new land.

@export var data : PlaceableData
@export_range(0.0, 1.0) var chance := 0.15   # per cell
