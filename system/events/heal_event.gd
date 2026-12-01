class_name HealEvent
extends CombatEvent

## And the actual computed, rounded up integer amount to deliver
var amount : float

func _init(p_source : Entity, p_target : Entity, p_amount : float) -> void:
	super(p_source, p_target)
	amount = p_amount

func resolve() -> void:
	target.heal(amount)
