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
	p_damage_tag : DamageAndDoT.DamageTag,
	p_ignore_shield : bool = false, 
	) -> void:
	
	super(p_source, p_target)
	damage_type = p_damage_type
	amount = p_amount
	damage_tag = p_damage_tag
	ignore_shield = p_ignore_shield

func resolve() -> void:
	var null_source_or_self_damage := source == null or source == target
	var multiplier := 1.0 if null_source_or_self_damage else source.get_final_damage_dealt_true_multiplicative()	
	
	## Pre-damage taken context here
	var pre_damage_taken_context := PreDamageTakenContext.new(
		target, 
		amount,
		multiplier,
		target.get_final_damage_received_true_multiplicative(),
		source,
		damage_type,
		damage_tag,
		ignore_shield
	)
	target.execute_hooks(StatusEffectPriorityList.CheckpointType.PRE_DAMAGE_TAKEN, pre_damage_taken_context)
	
	target.take_damage(damage_type, amount * multiplier, ignore_shield)
