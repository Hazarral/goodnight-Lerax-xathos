@tool
class_name Encounter
extends Resource

enum EncounterType {
	BASIC,
	ELITE,
	BOSS
}

## The type of the encounter, semantically. Boss is only for final boss of a world.
@export var type : EncounterType

## The enemies that will participate in this fight. The sixth enemy onward will be reinforcement
@export var enemy_templates : Array[EntityTemplate]:
	set (value):
		enemy_templates = value
		validate()

func validate() -> void:
	for enemy_template in enemy_templates:
		if enemy_template == null:
			push_warning("Encounter [%s]: found null enemy template" % resource_path)
		elif enemy_template.is_player_faction:
			push_warning("Encounter [%s]: invalid enemy template [%s]" % [resource_path, enemy_template.resource_path])

func get_enemy_templates() -> Array[EntityTemplate]:
	return enemy_templates
