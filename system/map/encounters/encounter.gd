class_name Encounter
extends Resource

@export var enemy_templates : Array[EntityTemplate]

func _init() -> void:
	for enemy_template in enemy_templates:
		assert(enemy_template != null, "Encounter: found null enemy template")
		assert(not enemy_template.is_player_faction, "Encounter: found enemy templates on player faction")
