class_name TheInevitableDawn
extends StatusEffect

const BASE_DAMAGE := 50
const POTENCY_SCALING := 0.3
const MASTERY_SCALING := 0.3
const MAX_HP_SCALING := 0.08
const DAMAGE_TYPE := DamageAndDoT.DamageType.PHYSICAL

const DESCRIPTION := "Whenever Zarith successfully casts an action, deals [color=%s]%s Physical Damage (%s + %sP + %sM + %s%% of Zarith's maximum Health)[/color] to all living enemies."

func _init() -> void:
	registered_checkpoints = [
		StatusEffectPriorityList.CheckpointType.POST_CAST_SUCCESS
	]
	
	is_permanent = true

## This is Roslum's Tier 3 passive
func register_hooks(manager : StatusEffectManager) -> void:
	manager.register_hook(
		registered_checkpoints[0],
		HookBinding.new(self, StatusEffectPriorityList.THE_INEVITABLE_DAWN_POST_CAST_SUCCESS, _damage_all_enemies)
	)

func _get_damage_amount() -> float:
	return (
		BASE_DAMAGE
		+ POTENCY_SCALING * source.get_potency()
		+ MASTERY_SCALING * source.get_mastery()
		+ MAX_HP_SCALING * source.get_max_hp()
	)

func get_description() -> String:
	return DESCRIPTION % [
		DamageAndDoT.get_damage_color_hex(DAMAGE_TYPE),
		DisplayUtility.formatted_val(_get_damage_amount()),
		DisplayUtility.formatted_val(BASE_DAMAGE),
		DisplayUtility.formatted_val(POTENCY_SCALING),
		DisplayUtility.formatted_val(MASTERY_SCALING),
		DisplayUtility.formatted_val(MAX_HP_SCALING * 100.0)
	]

func attaches_to_caster() -> bool:
	return true

func _damage_all_enemies(_context : PostCastSuccessContext) -> void:
	var final_amount := _get_damage_amount()
	
	var multi_damage_event := MultiCombatEvent.new(source)
	for entity in CombatSystem.get_valid_targets(ActionEvent.TargetFaction.ENEMY, ActionEvent.TargetState.ALIVE):
		var damage_event := DamageEvent.new(
			source, 
			entity, 
			DAMAGE_TYPE, 
			final_amount, 
			DamageAndDoT.DamageTag.PROC
		)
		multi_damage_event.add_event(damage_event)
	
	CombatSystem.register_multi_combat_event(multi_damage_event)
	CombatSystem.process_combat_event_queue()
