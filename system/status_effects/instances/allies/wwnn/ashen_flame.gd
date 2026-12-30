class_name AshenFlame
extends StatusEffect

const BURN_BASE_DAMAGE := 100.0
const BURN_STACKS := 1
const BURN_DURATION := 5
const DOT_TYPE := DamageAndDoT.DoT.BURN

const DESCRIPTION := "The flame of the God of Fire and Ash. Whenever any entity ends their turn, inflicts [color=%s]%d Stack%s[/color] of [color=%s]%s[/color] at [color=%s]%d Base Damage[/color] for [color=%s]%d Turn%s[/color] to all enemies."

func _init() -> void:
	registered_checkpoints = [
		StatusEffectPriorityList.CheckpointType.TURN_END
	]
	
	is_permanent = true

## This is Roslum's Tier 3 passive
func register_hooks(manager : StatusEffectManager) -> void:
	manager.register_hook(
		registered_checkpoints[0],
		HookBinding.new(self, StatusEffectPriorityList.ASHEN_FLAME_TURN_END, _apply_burn)
	)

func get_description() -> String:
	var damage_color := DamageAndDoT.get_damage_color_hex(DamageAndDoT.get_damage_type(DOT_TYPE))
	
	return DESCRIPTION % [
		DamageAndDoT.GENERIC_COLOR_HEX, BURN_STACKS, DisplayUtility.plural_ending(BURN_STACKS),
		damage_color, DamageAndDoT.get_damage_over_time_name(DOT_TYPE),
		damage_color, BURN_BASE_DAMAGE,
		DamageAndDoT.GENERIC_COLOR_HEX, BURN_DURATION, DisplayUtility.plural_ending(BURN_DURATION)
	]

func attaches_to_caster() -> bool:
	return true

func _apply_burn(_context : TurnEndContext) -> void:
	var targets := CombatSystem.get_valid_targets(ActionEvent.TargetFaction.ENEMY, ActionEvent.TargetState.ALL)
	for target in targets:
		var burn_instance := BurnInstance.new(source, target, DamageAndDoT.DamageType.FIRE, BURN_BASE_DAMAGE, BURN_STACKS, BURN_DURATION)
		target.apply_dot(burn_instance)
