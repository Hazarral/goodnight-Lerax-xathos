class_name Iceborne
extends StatusEffect

const BASE_EFFECTIVENESS := 20.0
const POTENCY_COEFFICIENT := 0.2
const DAMAGE_TYPE := DamageAndDoT.DamageType.ICE
const DAMAGE_TAG := DamageAndDoT.DamageTag.PROC
const IGNORE_SHIELD := true

const DESCRIPTION := "C'ele's direct hits deal an extra [color=%s]%s%% = (%s + %sP)%% of the original hit as Ice Damage[/color] ignoring shields."

func _init() -> void:
	registered_checkpoints = [
		StatusEffectPriorityList.CheckpointType.PRE_DAMAGE_TAKEN
	]
	
	is_permanent = true

## This is Roslum's Tier 3 passive
func register_hooks(manager : StatusEffectManager) -> void:
	manager.register_hook(
		registered_checkpoints[0],
		HookBinding.new(self, StatusEffectPriorityList.ICEBORNE_PRE_DAMAGE_TAKEN, _deal_damage)
	)

func _get_effectiveness(use_percent : bool) -> float:
	var val := BASE_EFFECTIVENESS + POTENCY_COEFFICIENT * source.get_potency()
	if use_percent:
		return val
	
	return val / 100.0

func get_description() -> String:
	return DESCRIPTION % [
		DamageAndDoT.get_damage_color_hex(DAMAGE_TYPE),
		DisplayUtility.formatted_val(_get_effectiveness(true)),
		DisplayUtility.formatted_val(BASE_EFFECTIVENESS),
		DisplayUtility.formatted_val(POTENCY_COEFFICIENT)
	]

func attaches_to_caster() -> bool:
	return true

func _deal_damage(context : PreDamageTakenContext) -> void:
	if context.source != source:
		#print("Found %s =/= %s" % [
			#context.source.get_entity_name_with_suffix(),
			#source.get_entity_name_with_suffix()
		#])
		return
	
	if context.tag != DamageAndDoT.DamageTag.DIRECT:
		#print("Found non-direct damage dealt by %s" % context.source.get_entity_name_with_suffix())
		return
	
	## Use raw damage since this event will automatically apply it again
	var raw_damage := context.raw_damage * _get_effectiveness(false)
	var damage_event = DamageEvent.new(
		source,
		context.entity,
		DAMAGE_TYPE,
		raw_damage,
		DAMAGE_TAG,
		IGNORE_SHIELD
	)
	CombatSystem.inject_combat_event(damage_event)
