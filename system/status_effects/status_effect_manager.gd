class_name StatusEffectManager
extends RefCounted

var effects : Array[StatusEffect] = []

## Array is actually Array[HookBinding]
var _hooks : Dictionary[StatusEffectPriorityList.CheckpointType, Array] = {}

func _init() -> void:
	for checkpoint in StatusEffectPriorityList.CheckpointType.values():
		_hooks[checkpoint] = [] as Array[HookBinding]

func clear() -> void:
	for effect in effects:
		effect.clear()
	effects.clear()

func get_status_effects() -> Array[StatusEffect]:
	return effects

func register_hook(type : StatusEffectPriorityList.CheckpointType, binding : HookBinding) -> void:
	_hooks[type].append(binding)
	_hooks[type].sort_custom(StatusEffectPriorityList.compare_priority)

func remove_effect_hooks(effect: StatusEffect) -> void:
	for checkpoint in effect.registered_checkpoints:
		var arr : Array = _hooks[checkpoint]
		for i in range(arr.size() - 1, -1, -1):
			if arr[i].source_effect == effect:
				arr.remove_at(i)

func execute_effect_hooks(type: StatusEffectPriorityList.CheckpointType, context : CheckpointContext) -> void:
	var hooks_snapshot := _hooks[type].duplicate(false)
	for hook : HookBinding in hooks_snapshot:
		if hook not in _hooks[type]:
			continue
		
		hook.execute.call(context)

func apply_status_effect(effect : StatusEffect, caster : Entity, chosen_target : Entity) -> void:
	var existing := _find_matching_effect(effect)
	if existing:
		if not existing.is_permanent:
			existing.reset_duration()
		return
	
	# Register this specific effect instance to the system so we can auto hook
	effect.reset_duration()
	# print("%s has duration %d, is permanent = %s" % [effect.effect_name, effect.duration, effect.is_permanent])
	effects.append(effect)
	CombatSystem.register_status_effect(effect)
	
	# No longer register hook to self automatically
	effect.on_applied(chosen_target, caster)
	effect.status_expired.connect(remove_status_effect)
	effect.status_purged.connect(remove_status_effect)

func tick_down(entity : Entity) -> void:
	var effects_snapshot := effects.duplicate(false)
	for effect in effects_snapshot:
		if effect not in effects:
			continue
		
		var status_effect_tick_down_context := PreStatusEffectTickDownContext.new(entity, effect, effect.duration)
		execute_effect_hooks(StatusEffectPriorityList.CheckpointType.PRE_STATUS_EFFECT_TICK_DOWN, status_effect_tick_down_context)
		
		if effect not in effects:
			continue  # removed by the hook just fired
		
		effect.tick_down()

func _find_matching_effect(effect : StatusEffect) -> StatusEffect:
	for e in effects:
		if e.owner == effect.owner and e.get_script() == effect.get_script():
			return e
	return null

func remove_status_effect(effect : StatusEffect) -> void:
	if effect not in effects:
		return
	
	# Immediately invalidate hook execution first, then clean up
	# This removes it from the registry entirely, no observation cleanup needed
	effects.erase(effect)
	CombatSystem.remove_status_effect(effect)
	
	var combat_log_entry := StatusEffectRemovedCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		effect.owner,
		"Status Effect removed",
		effect
	)
	CombatLog.register(combat_log_entry)
