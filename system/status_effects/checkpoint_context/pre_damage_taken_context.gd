class_name PreDamageTakenContext
extends CheckpointContext

var raw_damage : float
var final_damage_dealt_multiplier : float
var final_damage_received_multiplier : float
var source : Entity
var type : DamageAndDoT.DamageType
var tag : DamageAndDoT.DamageTag
var ignore_shield : bool

func _init(
	p_entity : Entity, 
	p_raw_damage : float, 
	p_final_damage_dealt_multiplier : float,
	p_final_damage_received_multiplier : float, 
	p_source : Entity,
	p_type : DamageAndDoT.DamageType,
	p_tag : DamageAndDoT.DamageTag,
	p_ignore_shield : bool
) -> void:
	super(p_entity)
	raw_damage = p_raw_damage
	final_damage_dealt_multiplier = p_final_damage_dealt_multiplier
	final_damage_received_multiplier = p_final_damage_received_multiplier
	source = p_source
	type = p_type
	tag = p_tag
	ignore_shield = p_ignore_shield
