class_name TagBonus
extends Resource
## "Earn this much extra for every matching tag nearby."

@export var tag : StringName
@export var amount := 1    # negative = penalty
@export var reach := 1     # in cells. 0 = the ground it stands on (island, continent)
