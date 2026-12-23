class_name DamageEvent 
extends CombatEvent

## What damage type? There are 9 damage types
var damage_type : DamageAndDoT.DamageType

## And the actual computed, rounded up integer amount to deliver
var amount : float

## If true, this will deal damage to HP no matter what
var ignore_shield : bool

## The damage tag used by this instance
var damage_tag : DamageAndDoT.DamageTag

func _init(
	p_source : Entity, p_target : Entity, 
	p_damage_type : DamageAndDoT.DamageType, 
	p_amount : float, 
	p_ignore_shield : bool = false, 
	p_damage_tag : DamageAndDoT.DamageTag = DamageAndDoT.DamageTag.DIRECT
	) -> void:
	
	super(p_source, p_target)
	damage_type = p_damage_type
	amount = p_amount
	ignore_shield = p_ignore_shield
	damage_tag = p_damage_tag

func resolve() -> void:
	var null_source_or_self_damage := source == null or source == target
	var multiplier := 1.0 if null_source_or_self_damage else source.get_final_damage_dealt_true_multiplicative()	
	target.take_damage(damage_type, amount * multiplier, ignore_shield)
