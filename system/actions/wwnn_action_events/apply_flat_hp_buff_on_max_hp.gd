@tool
class_name ApplyFlatHPBuffOnMaxHP
extends ActionEvent

@export var buff_name : StringName
@export var max_hp_scaling : float
@export var initial_stacks : int = 1

func resolve(source : Entity, inherited_targets : Array[Entity], _potency : int, _mastery : int) -> bool:
	var targets : Variant = await get_targets(source, inherited_targets)
	if targets == null:
		## Already cancelled!
		return false
	
	var hp_buff := BuffAndDebuff.new()
	hp_buff.buff_and_debuff_name = buff_name
	hp_buff.health_additive = source.get_max_hp() * max_hp_scaling
	
	for entity : Entity in targets:
		entity.apply_buff_and_debuff(hp_buff, initial_stacks)
	
	return true

func get_tags() -> Array[Utility.Tag]:
	return super() + [Utility.Tag.APPLY_BUFF]
