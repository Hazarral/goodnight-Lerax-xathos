@tool
class_name ApplyStatusEffectActionEvent
extends ActionEvent

## Effects will not stack, but can refresh
@export var status_effects : Array[StatusEffect] = []

func resolve(source : Entity, inherited_targets : Array[Entity], _potency : int, _mastery : int) -> bool:
	var targets : Variant = await get_targets(source, inherited_targets)
	if targets == null:
		## Already cancelled!
		return false
	
	for entity : Entity in targets:
		for effect in status_effects:
			print("Working for %s" % effect.effect_name)
			var attach_to := source if effect.attaches_to_caster() else entity
			attach_to.apply_status_effect(effect, source, entity)
	
	return true

func get_tags() -> Array[Utility.Tag]:
	return super() + [Utility.Tag.APPLY_STATUS_EFFECT]
