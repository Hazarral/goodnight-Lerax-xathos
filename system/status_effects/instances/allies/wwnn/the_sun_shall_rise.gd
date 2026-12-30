class_name TheSunShalRise
extends StatusEffect

const HP_BUFF := preload("res://system/buffs_and_debuffs/instances/wwnn_recruits/the_sun_shall_rise.tres")
const STACKS := 1

const DESCRIPTION := "Whenever Zarith successfully casts an action, he permanently gains [color=%s]%s%s Health[/color] and [color=%s]%s%s%% Health[/color]. This effect can stack infinitely."

func _init() -> void:
	registered_checkpoints = [
		StatusEffectPriorityList.CheckpointType.POST_CAST_SUCCESS
	]
	
	is_permanent = true

## This is Roslum's Tier 3 passive
func register_hooks(manager : StatusEffectManager) -> void:
	manager.register_hook(
		registered_checkpoints[0],
		HookBinding.new(self, StatusEffectPriorityList.THE_SUN_SHALL_RISE_POST_CAST_SUCCESS, _increase_hp)
	)

func get_description() -> String:
	var health_additive := HP_BUFF.health_additive * STACKS
	var health_additive_multiplicative := HP_BUFF.health_additive_multiplicative * STACKS

	return DESCRIPTION % [
		DisplayUtility.get_color_hex(health_additive, 0.0, false),
		DisplayUtility.display_sign(health_additive),
		DisplayUtility.formatted_val(health_additive),

		DisplayUtility.get_color_hex(health_additive_multiplicative, 0.0, false),
		DisplayUtility.display_sign(health_additive_multiplicative),
		DisplayUtility.formatted_val(health_additive_multiplicative * 100.0)
	]

func attaches_to_caster() -> bool:
	return true

func _increase_hp(_context : PostCastSuccessContext) -> void:
	source.apply_buff_and_debuff(HP_BUFF, STACKS)
