@tool
class_name ApplyFlatHPBuffOnMaxHP
extends ActionEvent

@export var buff_name : StringName
@export var max_hp_scaling : float
@export_range(1, 999, 1, "or_greater") var duration : int = 1
@export var is_permanent : bool
@export var initial_stacks : int = 1
@export var max_stacks : int = 1
@export var has_unlimited_stacking : bool

func resolve(source : Entity, inherited_targets : Array[Entity], _potency : int, _mastery : int) -> bool:
	var targets : Variant = await get_targets(source, inherited_targets)
	if targets == null:
		## Already cancelled!
		return false
	
	var hp_buff := BuffAndDebuff.new()
	hp_buff.buff_and_debuff_name = buff_name
	hp_buff.duration = duration
	hp_buff.is_permanent = is_permanent
	
	assert(max_stacks > 0, "ApplyFlatHPBuffOnMaxHP has non-positive max_stacks %d" % max_stacks)
	hp_buff.max_stacks = max_stacks
	hp_buff.has_unlimited_stacking = has_unlimited_stacking
	hp_buff.health_additive = source.get_max_hp() * max_hp_scaling
	
	for entity : Entity in targets:
		entity.apply_buff_and_debuff(hp_buff, initial_stacks)
	
	return true

func get_tags() -> Array[Utility.Tag]:
	return super() + [Utility.Tag.APPLY_BUFF]
