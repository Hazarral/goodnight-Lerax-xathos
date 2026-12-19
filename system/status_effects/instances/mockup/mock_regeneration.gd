class_name MockRegeneration
extends StatusEffect

const HEAL_AMOUNT := 100.0

func _init() -> void:
	registered_checkpoints = [
		StatusEffectPriorityList.CheckpointType.TURN_END
	]

func register_hooks(manager : StatusEffectManager) -> void:
	manager.register_hook(
		registered_checkpoints[0],
		HookBinding.new(self, 0, _heal)
	)

func on_applied(_target : Entity, _caster : Entity) -> void:
	duration = default_duration

func _heal(_context : TurnEndContext) -> void:
	print("MockRegeneration triggered")
	CombatSystem.register_combat_event(
		HealEvent.new(source, owner, HEAL_AMOUNT)
	)
	CombatSystem.process_combat_event_queue()
