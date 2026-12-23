class_name AGiftOfLife
extends StatusEffect

const BASE_HEALING := 100
const POTENCY_SCALING := 10.0
const MASTERY_SCALING := 10.0

const DAMAGE_RECEIVED_REDUCTION_BUFF := preload("res://system/buffs_and_debuffs/instances/a_gift_of_life.tres")

const DESCRIPTION := "On death, grants all player characters 0.8x Final Damage Received for 1 Turn and heals them for %.2f Health." 

func _init() -> void:
	registered_checkpoints = [
		StatusEffectPriorityList.CheckpointType.POST_DEATH
	]

func register_hooks(manager : StatusEffectManager) -> void:
	manager.register_hook(
		registered_checkpoints[0],
		HookBinding.new(self, StatusEffectPriorityList.A_GIFT_OF_LIFE_POST_DEATH, _trigger)
	)

## Passives are semantically forced to implement this as true even if inconsequential
func attaches_to_caster() -> bool:
	return true

func _get_heal_amount() -> float:
	return BASE_HEALING + POTENCY_SCALING * source.get_potency() + MASTERY_SCALING * source.get_mastery()

func _trigger(_context : DeathContext) -> void:
	## Grant buff first, then heal
	var heal_amount := _get_heal_amount()
	var multi_heal_event := MultiCombatEvent.new(source)
	for entity in CombatSystem.get_valid_targets(ActionEvent.TargetFaction.PLAYER, ActionEvent.TargetState.ALL):
		entity.apply_buff_and_debuff(DAMAGE_RECEIVED_REDUCTION_BUFF)
		var heal_event := HealEvent.new(source, entity, heal_amount)
		multi_heal_event.add_event(heal_event)
	CombatSystem.register_multi_combat_event(multi_heal_event)
	CombatSystem.process_combat_event_queue()
	
	## Auto remove
	_expire()

func get_description() -> String:
	return DESCRIPTION % _get_heal_amount()
