@tool
class_name ApplyBuffAndDebuffActionEvent
extends ActionEvent

@export var buff_and_debuff : BuffAndDebuff
@export var initial_stacks : int = 1

func resolve(source : Entity, inherited_targets : Array[Entity], _potency : int, _mastery : int) -> bool:
	var targets : Variant = await get_targets(source, inherited_targets)
	if targets == null:
		## Already cancelled!
		return false
	
	for entity : Entity in targets:
		entity.apply_buff_and_debuff(buff_and_debuff, initial_stacks)
	
	return true

func get_tags() -> Array[Utility.Tag]:
	return super() + [Utility.Tag.APPLY_BUFF, Utility.Tag.APPLY_DEBUFF]
