class_name TheShadowsGnaw
extends StatusEffect

const BASE_HP_THRESHOLD := 500.0
const MASTERY_COEFFICIENT_HP_THRESHOLD := 25.0
const MAX_HP_COEFFICIENT_HP_THRESHOLD := 0.2

const BASE_DAMAGE := 10.0
const MASTERY_COEFFICIENT_DAMAGE := 2.0
const MISSING_HP_COEFFICIENT_DAMAGE := 0.02
const DAMAGE_TYPE := DamageAndDoT.DamageType.VOID
const DAMAGE_TAG := DamageAndDoT.DamageTag.PROC
const IGNORE_SHIELD := false

const DESCRIPTION := "When enemies below [color=%s]%s + %s%% Max Health (%s + %sM + %s%% Max Health)[/color] take direct damage from Begargh's allies, Begargh deals an additional [color=%s]%s + %s%% Missing Health (%s + %sM + %s%% Missing Health) as Void Damage[/color] to that target."

func _init() -> void:
	registered_checkpoints = [
		StatusEffectPriorityList.CheckpointType.PRE_DAMAGE_TAKEN
	]
	
	is_permanent = true

func register_hooks(manager : StatusEffectManager) -> void:
	manager.register_hook(
		registered_checkpoints[0],
		HookBinding.new(self, StatusEffectPriorityList.THE_SHADOWS_GNAW_PRE_DAMAGE_TAKEN, _deal_damage)
	)

func get_description() -> String:
	var mastery := source.get_mastery()
	var hp_percentage := MAX_HP_COEFFICIENT_HP_THRESHOLD * 100.0
	var missing_hp_percentage := MISSING_HP_COEFFICIENT_DAMAGE * 100.0

	return DESCRIPTION % [
		DamageAndDoT.HEALTH_COLOR_HEX,
		DisplayUtility.formatted_val(BASE_HP_THRESHOLD + MASTERY_COEFFICIENT_HP_THRESHOLD * mastery),
		DisplayUtility.formatted_val(hp_percentage),
		DisplayUtility.formatted_val(BASE_HP_THRESHOLD),
		DisplayUtility.formatted_val(MASTERY_COEFFICIENT_HP_THRESHOLD),
		DisplayUtility.formatted_val(hp_percentage),

		DamageAndDoT.get_damage_color_hex(DAMAGE_TYPE),
		DisplayUtility.formatted_val(BASE_DAMAGE + MASTERY_COEFFICIENT_DAMAGE * mastery),
		DisplayUtility.formatted_val(missing_hp_percentage),
		DisplayUtility.formatted_val(BASE_DAMAGE),
		DisplayUtility.formatted_val(MASTERY_COEFFICIENT_DAMAGE),
		DisplayUtility.formatted_val(missing_hp_percentage)
	]

func attaches_to_caster() -> bool:
	return true

func _get_hp_threshold(target : Entity) -> int:
	return ceili(
		BASE_HP_THRESHOLD 
		+ MASTERY_COEFFICIENT_HP_THRESHOLD * source.get_mastery() 
		+ MAX_HP_COEFFICIENT_HP_THRESHOLD * target.get_max_hp()
	)

func _get_raw_proc_damage(target : Entity) -> float:
	return (
		BASE_DAMAGE
		+ MASTERY_COEFFICIENT_DAMAGE * source.get_mastery()
		+ MISSING_HP_COEFFICIENT_DAMAGE * target.get_missing_hp()
	)

func _deal_damage(context : PreDamageTakenContext) -> void:
	if context.source == source:
		return
	
	if context.tag != DamageAndDoT.DamageTag.DIRECT:
		return
	
	var hp_threshold := _get_hp_threshold(context.entity)
	if context.entity.get_current_hp() >= hp_threshold:
		return
	
	var damage_event = DamageEvent.new(
		source,
		context.entity,
		DAMAGE_TYPE,
		_get_raw_proc_damage(context.entity),
		DAMAGE_TAG,
		IGNORE_SHIELD
	)
	CombatSystem.inject_combat_event(damage_event)
