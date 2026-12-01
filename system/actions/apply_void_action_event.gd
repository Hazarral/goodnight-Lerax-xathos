@tool
class_name ApplyVoidActionEvent
extends ActionEvent

@export var stacks : int

func resolve(source : Entity, inherited_targets : Array[Entity], _potency : int, _mastery : int) -> bool:
	var targets : Variant = await get_targets(source, inherited_targets)
	if targets == null:
		## Already cancelled!
		return false
	
	for entity : Entity in targets:
		entity.apply_void(stacks)
	
	return true

func get_tags() -> Array[Utility.Tag]:
	return super() + [Utility.Tag.APPLY_VOID]
