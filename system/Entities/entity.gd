class_name Entity
extends RefCounted

var template : EntityTemplate
var magnification : float

var current_hp : int
var _base_max_shields : PackedInt64Array
var current_shields : PackedInt64Array
var current_potency : int
var current_mastery : int
var current_action_point : int

enum State {
	ALIVE,
	DEAD
}

## Used for targeting
var current_state := State.ALIVE

## This is for looting the corpse via consumption
var is_looted := false

var active_dots : Array[DoTInstanceArray] = []
var void_instance : VoidInstance = null

var known_actions : Array[KnownAction]

var status_effect_manager := StatusEffectManager.new()
var buff_and_debuff_manager := BuffAndDebuffManager.new()

## This is for distinguishing entities with the exact same name based on field position
var display_suffix : int = -1

enum ShieldState {
	NO_SHIELD,		## No shield at all, all max == 0
	FULLY_SHIELDED, ## All active shields are not broken
	BREACHED,		## At least 1 active shield is breached
	ALL_BREACHED	## All active shields are breached
}

const SHIELD_STATE_NAME : Dictionary[ShieldState, String] = {
	ShieldState.NO_SHIELD : "[No Shield]",
	ShieldState.FULLY_SHIELDED : "[Fully Shielded]",
	ShieldState.BREACHED : "[Shield Breached]",
	ShieldState.ALL_BREACHED : "[All Shield Breached]"
}

const END_TURN_INDEX := -1

## Template will be duplicated
func _init(base_template : EntityTemplate, p_magnification : float = 1.0) -> void:	
	template = base_template
	magnification = p_magnification
	
	assert(base_template.ai_profile != null, "AI Profile is null!")
	
	current_hp = get_max_hp()
	current_potency = get_potency()
	current_mastery = get_mastery()
	setup_shields()
	setup_active_dot_arrays()
	setup_action_points()
	setup_innate_actions()
	
	current_state = State.ALIVE
	
	_check_innate_action_cost()
	_check_passives()

func clear() -> void:
	for dot_instance_array in active_dots:
		dot_instance_array.clear()
	
	for i in DamageAndDoT.ELEMENT_COUNT:
		active_dots[i] = DoTInstanceArray.new()
	
	void_instance = null
	
	for known_action in known_actions:
		known_action.clear()
	known_actions.clear()
	
	status_effect_manager.clear()
	buff_and_debuff_manager.clear()

func _check_passives() -> void:
	for passive in template.passives:
		assert(
			passive != null,
			"Null passive found in %s's template" % template.entity_name
		)

func _check_innate_action_cost() -> void:
	for action in template.innate_actions:
		assert(
			action.action_point_cost <= template.max_action_point, 
			"Action %s has higher cost than the template of %s's maximum AP of %d" % [
				action.action_name,
				template.entity_name,
				template.max_action_point
			]
		)

func _get_base_max_hp() -> float:
	return template.max_hp * magnification

func get_max_hp() -> int:
	return ceili(buff_and_debuff_manager.compute_health(_get_base_max_hp()))

func get_current_hp() -> int:
	return current_hp

func get_missing_hp() -> int:
	return get_max_hp() - current_hp

func _get_base_max_shield(i : int) -> float:
	return _base_max_shields[i] * magnification

func get_max_shield(i : int) -> int:
	return ceili(buff_and_debuff_manager.compute_shield(i, _get_base_max_shield(i)))

func _get_base_potency() -> float:
	return template.potency * magnification

func get_potency() -> int:
	return ceili(buff_and_debuff_manager.compute_potency(_get_base_potency()))

func _get_base_mastery() -> int:
	return floori(template.mastery * magnification)

func get_mastery() -> int:
	return ceili(buff_and_debuff_manager.compute_mastery(_get_base_mastery()))

func setup_shields() -> void:
	_base_max_shields = template.get_packed_shields()
	current_shields.resize(DamageAndDoT.ELEMENT_COUNT)
	for i in range(DamageAndDoT.ELEMENT_COUNT):
		current_shields[i] = get_max_shield(i)

func setup_active_dot_arrays() -> void:
	active_dots.resize(DamageAndDoT.ELEMENT_COUNT)
	for i in range(DamageAndDoT.ELEMENT_COUNT):
		active_dots[i] = DoTInstanceArray.new()

func setup_action_points() -> void:
	current_action_point = template.starting_action_point

func setup_innate_actions() -> void:
	for action in template.innate_actions:
		learn_action(action)

func setup_passives() -> void:
	for passive in template.passives:
		apply_status_effect(passive, self, self)

func get_entity_name_with_suffix() -> String:
	return template.entity_name + CombatSystem.get_entity_name_suffix(self)

func get_current_action_point() -> int:
	return current_action_point

func get_max_action_point() -> int:
	return template.max_action_point

func get_action_point_regen_per_turn() -> int:
	return template.action_point_regen_per_turn

func recover_action_point() -> void:
	current_action_point = mini(current_action_point + template.action_point_regen_per_turn, template.max_action_point)

func get_shield_state() -> ShieldState:
	if has_no_shields():
		return ShieldState.NO_SHIELD
	
	if are_all_shields_breached():
		return ShieldState.ALL_BREACHED
	
	if is_any_shield_breached():
		return ShieldState.BREACHED
	
	return ShieldState.FULLY_SHIELDED

func get_shield_state_name() -> String:
	return SHIELD_STATE_NAME.get(get_shield_state())

func has_shield(damage_type : DamageAndDoT.DamageType) -> bool:
	if damage_type == DamageAndDoT.DamageType.VOID:
		return false
	
	return get_max_shield(damage_type) > 0

func get_current_shield(index : int) -> int:
	return current_shields[index]

func is_any_shield_breached() -> bool:
	for i in range(DamageAndDoT.ELEMENT_COUNT):
		if get_max_shield(i) > 0 and current_shields[i] <= 0:
			return true
	return false

func are_all_shields_breached() -> bool:
	for i in range(DamageAndDoT.ELEMENT_COUNT):
		if get_max_shield(i) > 0 and current_shields[i] > 0:
			return false
	
	return true

func has_no_shields() -> bool:
	for i in range(DamageAndDoT.ELEMENT_COUNT):
		if get_max_shield(i) > 0:
			return false
	return true

func get_active_shield_indices() -> Array[int]:
	var arr : Array[int] = []
	for i in range(DamageAndDoT.ELEMENT_COUNT):
		if get_max_shield(i) > 0 and current_shields[i] > 0:
			arr.append(i)
	
	return arr

func get_active_shield_count() -> int:
	var result := 0
	for i in range(DamageAndDoT.ELEMENT_COUNT):
		if get_max_shield(i) > 0 and current_shields[i] > 0:
			result += 1
	
	return result

func get_total_max_shield() -> int:
	var result := 0
	
	for i in range(DamageAndDoT.ELEMENT_COUNT):
		result += get_max_shield(i)
	
	return result

func get_total_current_shield() -> int:
	var result := 0
	for shield in current_shields:
		result += shield
	
	return result

func has_dot(dot_type : DamageAndDoT.DoT) -> bool:
	return active_dots[dot_type].has_dot()

func has_any_dot() -> bool:
	for dot_instance_array in active_dots:
		if dot_instance_array.has_dot():
			return true
	
	return false

func get_active_dots() -> Array[DoTInstanceArray]:
	return active_dots.duplicate(true)

func has_void() -> bool:
	return void_instance != null

func get_void_stacks() -> int:
	if not has_void():
		return 0
	
	return void_instance.stacks

func get_void_elapsed_turns() -> int:
	if not has_void():
		return 0
	
	return void_instance.turns_elapsed

func get_current_void_damage() -> float:
	if not has_void():
		return 0
	
	return void_instance.get_current_damage(CombatSystem.get_the_draechen()) * get_final_damage_received_true_multiplicative()

func get_total_dot_tick_damage() -> int:
	## The total DoT tick next turn from all the instances
	var result := 0.0
	for dot_instance_array in active_dots:
		if not dot_instance_array.has_dot():
			continue
		
		result += dot_instance_array.calculate_total_damage()
	
	return ceili(result)

func get_total_attrition() -> int:
	var result := 0.0
	for dot_instance_array in active_dots:
		if not dot_instance_array.has_dot():
			continue
		
		result += dot_instance_array.calculate_total_attrition()
	
	return ceili(result)

func get_total_dot_instance_count() -> int:
	var result := 0
	for dot_instance_array in active_dots:
		result += dot_instance_array.get_instance_count()
	
	return result

func is_player_faction() -> bool:
	return template.is_player_faction

func apply_dot(dot_instance : DoTInstance) -> void:
	active_dots[dot_instance.damage_type].add_dot_instance(dot_instance)
	
	var combat_log_entry := DoTAfflictionCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"Affliction: Elemental DoT Affliction",
		dot_instance.duplicate()
	)
	CombatLog.register(combat_log_entry)

func apply_void(stacks : int) -> void:
	## NOTE: Technically is_plahyer_faction can never change, and must be opposite to this entity	
	if not has_void():
		void_instance = VoidInstance.new(self, stacks, is_player_faction())
	else:
		void_instance.apply_stacks(stacks)
	
	var combat_log_entry := VoidAfflictionCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"Affliction: Void Affliction",
		stacks
	)
	CombatLog.register(combat_log_entry)

func get_attrition(damage_type : DamageAndDoT.DamageType) -> float:
	if not (has_shield(damage_type) and active_dots[damage_type].has_dot()):
		return 0
	
	return active_dots[damage_type].calculate_total_attrition()

func get_damage_per_turn(damage_over_time : DamageAndDoT.DoT) -> float:
	return active_dots[damage_over_time].calculate_total_damage()

func take_damage(damage_type : DamageAndDoT.DamageType, incoming_damage : float, ignore_shield : bool = false) -> void:
	if current_state == State.DEAD:
		# NOTE: DoT will still tick later on, but not compute the damage.
		return
	
	# Reduce damage exactly once here
	var real_damage := ceili(incoming_damage * get_final_damage_received_true_multiplicative())
	
	if ignore_shield:
		_reduce_hp(damage_type, real_damage, ignore_shield)
		return
	
	# 1. Void Special Case
	if damage_type == DamageAndDoT.DamageType.VOID:
		if is_any_shield_breached() or has_no_shields():
			_reduce_hp(damage_type, real_damage, ignore_shield)
		else:
			_shield_cascade(damage_type, real_damage)
		return
		
	# 2. Resonance (Direct Match) Case
	if get_max_shield(damage_type) > 0:
		var shield_hp = current_shields[damage_type]
		
		if shield_hp > 0:
			var damage_to_shield = mini(shield_hp, real_damage)
			var was_broken_before := false	# Obviously not broken if > 0
			current_shields[damage_type] -= damage_to_shield
			
			if damage_to_shield > 0:
				var combat_log_entry := ResonanceDamageToShieldCombatLogEntry.new(
					CombatSystem.get_turn_counter(),
					self,
					"Damage: Resonance Element hit",
					damage_type,
					damage_to_shield
				)
				CombatLog.register(combat_log_entry)
			
			_resolve_shield_break(damage_type, was_broken_before)
			
			var surplus = real_damage - damage_to_shield
			if surplus > 0:
				_reduce_hp(damage_type, surplus, ignore_shield)
			
			return
		
		# Shield is broken, matching damage goes straight to HP
		_reduce_hp(damage_type, real_damage, ignore_shield)
		return
			
	# 3. Wrong Element Case (50% Penalty, hits weakest shield)
	_shield_cascade(damage_type, real_damage)

func _shield_cascade(damage_type : DamageAndDoT.DamageType, incoming_damage : int) -> void:
	var multiplier_against_shield := (
		DamageAndDoT.VOID_MULTIPLIER_AGAINST_SHIELD 
		if damage_type == DamageAndDoT.DamageType.VOID 
		else DamageAndDoT.PENALIZED_MULTIPLIER_AGAINST_SHIELD
	)
	
	var shields_before : PackedInt64Array = current_shields.duplicate()
	var remaining_damage : int = incoming_damage
	var active_shield_indices : Array[int] = get_active_shield_indices()
	
	while remaining_damage > 0 and not active_shield_indices.is_empty():
		## 1. Update X (active shield count) and M (minimum shield value) per iteration, need to recompute
		var active_shield_count := active_shield_indices.size()
		var minimum_shield_value := current_shields[active_shield_indices[0]]
		for i in range(1, active_shield_count):
			minimum_shield_value = mini(minimum_shield_value, current_shields[active_shield_indices[i]])
		
		# 2.0 penalized multiplier is guaranteed to be integer anyway
		var cost : int = int(active_shield_count * minimum_shield_value * multiplier_against_shield)
		
		## 2. Distribute damage equally before refunding
		for idx in active_shield_indices:
			current_shields[idx] -= minimum_shield_value
		
		## 3. Enough damage to pay, no refund
		if remaining_damage >= cost:
			remaining_damage -= cost
			active_shield_indices = get_active_shield_indices()
			continue
		
		## 4. Refund
		# Again, guaranteed to be integer
		var deficit_damage : int = cost - remaining_damage
		
		# Integer Ceil: If we are short even 1 damage point, we must refund the full shield point.
		# This perfectly mimics flooring the forward damage. The odd damage is absorbed and lost.
		var deficit_shield : int = int((deficit_damage + multiplier_against_shield - 1) / multiplier_against_shield)
		
		# Sort in descending order with elemental ordering as tiebreker for actual refunding
		active_shield_indices.sort_custom(func(a : int, b : int) -> bool:
			# Value first
			if current_shields[a] != current_shields[b]:
				return current_shields[a] > current_shields[b]
				
			# Then elemental enum index
			return a < b 
		)
		
		for idx in active_shield_indices:
			if deficit_shield <= 0:
				break
				
			var refund : int = mini(minimum_shield_value, deficit_shield)
			current_shields[idx] += refund
			deficit_shield -= refund
			
		# The damage was insufficient to wipe the layer. 
		# All remaining damage is fully absorbed by the shield, even if odd/inefficient.
		remaining_damage = 0
		break
	
	var pending_slot := CombatLog.reserve_slot()
	
	var damage_to_shield := PackedInt64Array()
	damage_to_shield.resize(DamageAndDoT.ELEMENT_COUNT)
	var total_shield_damage := 0
	for idx in range(current_shields.size()):
		var delta : int = shields_before[idx] - current_shields[idx]
		damage_to_shield[idx] = delta
		if delta > 0:
			total_shield_damage += delta
		_resolve_shield_break(idx, shields_before[idx] <= 0)
	
	var combat_log_entry := CascadeDamageToShieldCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"Damage: Shield Cascade Algorithm (SCA)",
		damage_type,
		total_shield_damage,
		damage_to_shield
	)
	CombatLog.fill_reserved_slot(pending_slot, combat_log_entry)
	
	if remaining_damage > 0:
		_reduce_hp(damage_type, remaining_damage)

func _resolve_shield_break(idx : int, was_broken_before : bool) -> void:
	if not was_broken_before and current_shields[idx] == 0:
		var shield_break_log_entry := ShieldBreakCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"Damage: Shield Break",
		idx as DamageAndDoT.DamageType
		)
		CombatLog.register(shield_break_log_entry)
		
		var post_shield_break_context := ShieldBreakContext.new(self, idx as DamageAndDoT.DamageType)
		status_effect_manager.execute_effect_hooks(StatusEffectPriorityList.CheckpointType.POST_SHIELD_BREAK, post_shield_break_context)
		
		if has_dot(DamageAndDoT.DoT.FROSTBITE):
			_trigger_frostbite_on_break(idx)

func _reduce_hp(damage_type : DamageAndDoT.DamageType, amount : int, ignore_shield : bool = false) -> void:
	if current_state == State.DEAD:
		return
	
	var current_hp_before := current_hp
	current_hp = maxi(0, current_hp - amount)
	var current_hp_after := current_hp
	
	var damage_to_hp_log := DamageToHPCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"Damage: _reduce_hp(...)",
		current_hp_before,
		current_hp_after,
		damage_type,
		amount,
		ignore_shield
	)
	CombatLog.register(damage_to_hp_log)
	
	var post_damage_to_hp_context := DamageToHPContext.new(self, amount, ignore_shield)
	status_effect_manager.execute_effect_hooks(StatusEffectPriorityList.CheckpointType.POST_DAMAGE_TO_HP_TAKEN, post_damage_to_hp_context)
	
	if current_hp <= 0:
		die()

func heal(raw_amount : float) -> void:
	if current_state == State.DEAD:
		print("You cannot bring back the dead by healing them, my dear")
		return
	
	var real_amount := raw_amount
	var hp_before_heal := current_hp
	
	if has_dot(DamageAndDoT.DoT.BLEED):
		real_amount = _get_bleed_healing_reduction_amount(raw_amount)
	
	# NOTE: Heal first, before rupture damage
	current_hp = mini(get_max_hp(), current_hp + ceili(real_amount))
	var hp_after_heal := current_hp
	
	var combat_log_entry := HealCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"Healing",
		raw_amount,
		ceili(real_amount),
		hp_before_heal,
		hp_after_heal
	)
	CombatLog.register(combat_log_entry)
	
	if has_dot(DamageAndDoT.DoT.BLEED):
		_trigger_bleed_rupture_damage(raw_amount)

func die() -> void:
	if current_state == State.DEAD:
		print("The dead is no more, but more can be lost.")
		return
	
	var death_context := DeathContext.new(self)
	status_effect_manager.execute_effect_hooks(
		StatusEffectPriorityList.CheckpointType.PRE_DEATH, 
		death_context
	)
	
	current_state = State.DEAD
	current_hp = 0
	
	var combat_log_entry := DeathCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"Death"
	)
	CombatLog.register(combat_log_entry)
	
	status_effect_manager.execute_effect_hooks(
		StatusEffectPriorityList.CheckpointType.POST_DEATH, 
		death_context
	)
	
	## Resolve poison effect here
	if has_dot(DamageAndDoT.DoT.POISON):
		_trigger_poison_explosion_on_death()
	
	if not is_player_faction():
		CombatSystem.backfill_reinforcements()
	
	if CombatSystem.is_current_actor(self):
		end_turn()
	
func begin_turn() -> void:
	var combat_log_entry := TurnStartCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"Begin Turn",
		current_state
	)
	CombatLog.register(combat_log_entry)
	
	var turn_start_context := TurnStartContext.new(self)
	status_effect_manager.execute_effect_hooks(
		StatusEffectPriorityList.CheckpointType.TURN_START, 
		turn_start_context
	)
	
	if current_state == State.DEAD:
		print("This target is dead! DoT, Status Effect, Buff and Debuff will still tick down")
		_resolve_void()
		_resolve_dot_tick_down()
		_resolve_status_effect_tick_down()
		_resolve_buff_and_debuff_tick_down()
		end_turn()
		return
	
	## Stage A: Shield regen + Attrition
	_regen_shields()
	
	## Stage B: Resolve Crumble splash effect 
	if has_dot(DamageAndDoT.DoT.CRUMBLE):
		_resolve_crumble_splash_effect()
	
	## Stage C: Resolve DoT (only the damage part)
	_resolve_dot_damage()
	
	## Stage D: Wind Shear blast effect
	if has_dot(DamageAndDoT.DoT.WIND_SHEAR):
		_resolve_wind_shear_spread_effect()
		_resolve_wind_shear_blast_effect()
	
	## Stage E: Void
	_resolve_void()
	
	## Stage F: Tick down on all DoT
	_resolve_dot_tick_down()
	
	if not CombatSystem.is_first_encounter_turn():
		## Stage G: Status Effect and buff/debuff tick down
		_resolve_status_effect_tick_down()
		_resolve_buff_and_debuff_tick_down()
	
	## Stage H: Actions
	start_action_phase()

func start_action_phase() -> void:
	print("%s is starting action phase..." % template.entity_name)
	if is_player_faction() or not GlobalSettings.use_utility_ai:
		## NOTE: The player will control, nothing special here
		return
	
	## TODO: AI goes here
	UtilityAI.start_turn(self)

func end_turn() -> void:
	if current_state == State.ALIVE:
		recover_action_point()
		tick_cooldowns()
	
	var combat_log_entry := TurnEndCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"Final: Turn Ended"
	)
	CombatLog.register(combat_log_entry)
	
	var turn_end_context := TurnEndContext.new(self)
	status_effect_manager.execute_effect_hooks(StatusEffectPriorityList.CheckpointType.TURN_END, turn_end_context)
	
	CombatSystem.on_turn_finished()
	EventBus.force_refresh_turn_ui.emit()

func learn_action(action : Action) -> void:
	known_actions.append(KnownAction.new(action, self))

func get_known_actions() -> Array[KnownAction]:
	return known_actions.duplicate(true)

func get_action(index : int) -> Action:
	## The caller has to supply a valid index, this method swill not check
	return known_actions[index].action

func get_action_ap_cost(index : int) -> int:
	return known_actions[index].get_ap_cost()

func get_action_cooldown_remaining(index : int) -> int:
	return known_actions[index].get_cooldown_remaining()

func get_action_base_cooldown(index : int) -> int:
	return known_actions[index].get_cooldown()

func is_castable(index : int) -> bool:
	return known_actions[index].is_castable()

func get_known_actions_size() -> int:
	return known_actions.size()

func get_ai_profile() -> AIProfile:
	if template.ai_profile == null:
		push_error("AIProfile is null for %s" % get_entity_name_with_suffix())
		return null
	
	return template.ai_profile

func get_total_bias(action_index : int) -> float:
	if action_index < END_TURN_INDEX:
		push_error("Invalid index for get_considerations(action_index : int): %d" % action_index)
		return 0.0
	
	if action_index == END_TURN_INDEX:
		return 0.0
	
	assert(template.ai_profile != null, "AI Profile is null!")
	return template.ai_profile.get_biases(known_actions[action_index].action.utility.utility_entries)

func get_considerations(action_index : int) -> Array[Utility.Consideration]:
	if action_index < END_TURN_INDEX:
		push_error("Invalid index for get_considerations(action_index : int): %d" % action_index)
		return []
	
	if action_index == END_TURN_INDEX:
		return []
	
	return known_actions[action_index].action.get_considerations().duplicate(true)

func tick_cooldowns() -> void:
	for known_action in known_actions:
		known_action.tick_cooldown()

func cast_action(index : int, preselected_target : Entity = null) -> void:
	if index == END_TURN_INDEX:
		## Special case for AI later
		end_turn()
		return
	
	var action_wrapper := known_actions[index]
	
	if not action_wrapper.is_castable():
		push_error("Cannot cast %s due to cooldown or AP cost!" % action_wrapper.get_action_name())
		return
	
	var pending_slot := CombatLog.reserve_slot()
	var cast_result := await action_wrapper.cast(preselected_target)
	
	if not cast_result.success:
		CombatLog.cancel_reserved_slot(pending_slot)
		print("Cast cancelled by target selection.")
		return
	
	var post_cast_success_context := PostCastSuccessContext.new(
		self, 
		cast_result.ap_spent, 
		action_wrapper.get_cooldown()
	)
	status_effect_manager.execute_effect_hooks(
		StatusEffectPriorityList.CheckpointType.POST_CAST_SUCCESS, 
		post_cast_success_context
	)
	
	var combat_log_entry := CastActionCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"H: Cast Success",
		known_actions[index].get_action_name(),
		known_actions[index].get_action_point_cost(),
		known_actions[index].get_cooldown()
	)
	CombatLog.fill_reserved_slot(pending_slot, combat_log_entry)
	
	if has_dot(DamageAndDoT.DoT.SHOCK):
		_trigger_shock_damage_on_action(cast_result)

##Combat turn stages below

func _regen_shields() -> void:
	var shield_before_regen := current_shields.duplicate()
	var attrition_list := PackedInt64Array()
	attrition_list.resize(DamageAndDoT.ELEMENT_COUNT)
	
	for i in range(DamageAndDoT.ELEMENT_COUNT):
		var effective_max := get_max_shield(i)
		
		if effective_max > 0:
			var attrition := ceili(get_attrition(i as DamageAndDoT.DamageType))
			current_shields[i] = maxi(0, effective_max - attrition)
			attrition_list[i] = attrition
		else:
			current_shields[i] = 0
			attrition_list[i] = 0
	
	var max_shields := PackedInt64Array()
	max_shields.resize(DamageAndDoT.ELEMENT_COUNT)
	for i in DamageAndDoT.ELEMENT_COUNT:
		max_shields[i] = get_max_shield(i)
	
	var shield_after_regen := current_shields.duplicate()
	var combat_log_entry := ShieldRegenCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"A: Shield Regen",
		max_shields,
		attrition_list,
		shield_before_regen,
		shield_after_regen
	)
	
	CombatLog.register(combat_log_entry)

func _resolve_crumble_splash_effect() -> void:
	var total_damage := active_dots[DamageAndDoT.DoT.CRUMBLE].calculate_total_damage()
	var highest_potency := active_dots[DamageAndDoT.DoT.CRUMBLE].get_highest_potency()
	var non_earth_shield_damage := DamageAndDoT.get_crumble_splash_damage(
		total_damage, 
		highest_potency
	)
	var multi_damage_event := MultiCombatEvent.new(null)
	var active_shield_indices := get_active_shield_indices()
	
	for idx in active_shield_indices:
		if idx as DamageAndDoT.DamageType == DamageAndDoT.DamageType.EARTH:
			continue
		
		# The damage is no longer limited by current shield and benefit from damage taken multiplier
		var damage_event := DamageEvent.new(
			null, 
			self, 
			idx as DamageAndDoT.DamageType, 
			non_earth_shield_damage,
			DamageAndDoT.DamageTag.EFFECT
		)
		multi_damage_event.add_event(damage_event)
	
	var combat_log_entry := CrumbleSplashCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"B: Crumble Shield Splash (Corrosion)",
		DamageAndDoT.get_crumble_splash_effectiveness(highest_potency)
	)
	CombatLog.register(combat_log_entry)
	
	CombatSystem.register_multi_combat_event(multi_damage_event)
	CombatSystem.process_combat_event_queue()

func _resolve_dot_damage() -> void:
	var has_current := has_dot(DamageAndDoT.DoT.CURRENT)
	for damage_over_time in DamageAndDoT.ELEMENT_COUNT:
		if has_dot(damage_over_time as DamageAndDoT.DoT):
			active_dots[damage_over_time].resolve_damage(self, has_current)

func _resolve_dot_tick_down() -> void:
	## NOTE: This is for decreasing duration afterward.
	for damage_over_time in DamageAndDoT.ELEMENT_COUNT:
		if has_dot(damage_over_time as DamageAndDoT.DoT):
			active_dots[damage_over_time].tick_down()

func _resolve_wind_shear_spread_effect() -> void:
	## NOTE: Damage Duplication is still sourced from the original sources
	var valid_targets = DamageAndDoT.get_wind_shear_special_effect_targets(self, is_player_faction())
	var damage_types : Array[DamageAndDoT.DamageType] = []
	var highest_mastery := active_dots[DamageAndDoT.DoT.WIND_SHEAR].get_highest_mastery()
	
	for dot_instance_array in active_dots:
		if not dot_instance_array.has_dot():
			continue
		
		if dot_instance_array.get_dot_type() == DamageAndDoT.DoT.WIND_SHEAR:
			continue
		
		damage_types.append(DamageAndDoT.get_damage_type(dot_instance_array.get_dot_type()))
		for instance in dot_instance_array.data:
			for target in valid_targets:
				var damage_event := DamageEvent.new(
					instance.source, 
					target, 
					instance.damage_type, 
					DamageAndDoT.get_wind_shear_spread_damage(instance.calculate_damage(), highest_mastery),
					DamageAndDoT.DamageTag.EFFECT
				)
				
				CombatSystem.register_combat_event(damage_event)
	
	if not damage_types.is_empty():
		var combat_log_entry := WindShearSpreadCombatLogEntry.new(
			CombatSystem.get_turn_counter(),
			self,
			"D: Wind Shear Spread",
			damage_types,
			valid_targets,
			DamageAndDoT.get_wind_shear_spread_effectiveess(highest_mastery)
		)
		CombatLog.register(combat_log_entry)
	
	CombatSystem.process_combat_event_queue()

func _resolve_wind_shear_blast_effect() -> void:
	## NOTE: The blast is sourced from the emitter, aka this entity
	var valid_targets = DamageAndDoT.get_wind_shear_special_effect_targets(self, is_player_faction())
	
	var total_wind_shear_damage := active_dots[DamageAndDoT.DoT.WIND_SHEAR].calculate_total_damage()
	var highest_potency := active_dots[DamageAndDoT.DoT.WIND_SHEAR].get_highest_potency()
	
	## +1 due to "self" being filtered
	var afflicted_count := valid_targets.size() + 1
	
	for target in valid_targets:
		var damage_event := DamageEvent.new(
			null,
			target,
			DamageAndDoT.DamageType.WIND,
			DamageAndDoT.get_wind_shear_blast_damage(
				total_wind_shear_damage,
				highest_potency,
				afflicted_count
			),
			DamageAndDoT.DamageTag.EFFECT
		)
		
		CombatSystem.register_combat_event(damage_event)
	
	if not valid_targets.is_empty():
		var combat_log_entry := WindShearBlastCombatLogEntry.new(
			CombatSystem.get_turn_counter(),
			self,
			"D: Wind Shear Blast",
			valid_targets,
			DamageAndDoT.get_wind_shear_blast_effectiveness(highest_potency, afflicted_count)
		)
		CombatLog.register(combat_log_entry)
	
	CombatSystem.process_combat_event_queue()

func _trigger_frostbite_on_break(idx : int) -> void:
	var combat_log_entry := FrostbiteShatterCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"Async: Frostbite Shield Shatter",
		idx as DamageAndDoT.DamageType
	) 
	CombatLog.register(combat_log_entry)
	
	var multiplier : float = DamageAndDoT.FROSTBITE_ICE_SHIELD_BREAK_COEFFICIENT if ((idx as DamageAndDoT.DamageType) == DamageAndDoT.DamageType.ICE) else DamageAndDoT.FROSTBITE_NON_ICE_SHIELD_BREAK_COEFFICIENT
	var damage_event := DamageEvent.new(
		null,
		self,
		DamageAndDoT.DamageType.ICE,
		multiplier * get_max_shield(idx),
		DamageAndDoT.DamageTag.EFFECT,
		true
	)
	
	CombatSystem.inject_combat_event(damage_event)

func _get_bleed_healing_reduction_amount(heal_amount : float) -> float:
	var highest_mastery := active_dots[DamageAndDoT.DoT.BLEED].get_highest_mastery()
	var healing_reduction := DamageAndDoT.get_bleed_healing_reduction(highest_mastery)
	return maxf(0, heal_amount * (1 - healing_reduction))

func _trigger_bleed_rupture_damage(heal_amount : float) -> void:
	var highest_mastery := active_dots[DamageAndDoT.DoT.BLEED].get_highest_mastery()
	var highest_potency := active_dots[DamageAndDoT.DoT.BLEED].get_highest_potency()
	var stacks_count := active_dots[DamageAndDoT.DoT.BLEED].get_all_stacks_count()
	var total_bleed_damage := active_dots[DamageAndDoT.DoT.BLEED].calculate_total_damage()
	
	var anti_heal_damage := DamageAndDoT.get_bleed_anti_heal_damage(total_bleed_damage, heal_amount, highest_mastery, highest_potency, stacks_count)
	var damage_event := DamageEvent.new(
		null,
		self,
		DamageAndDoT.DamageType.PHYSICAL,
		anti_heal_damage,
		DamageAndDoT.DamageTag.EFFECT,
		true,
	)
	
	var combat_log_entry := BleedRuptureCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"Async: Bleed Rupture on Heal",
		DamageAndDoT.get_bleed_healing_reduction(highest_mastery),
		DamageAndDoT.get_bleed_anti_heal_flat_damage_bonus(highest_potency, stacks_count)
	)
	CombatLog.register(combat_log_entry)
	
	CombatSystem.inject_combat_event(damage_event)

func _trigger_poison_explosion_on_death() -> void:
	var valid_targets := DamageAndDoT.get_poison_special_effect_targets(self, is_player_faction())
	var highest_mastery := active_dots[DamageAndDoT.DoT.POISON].get_highest_mastery()
	var explosion_damage := DamageAndDoT.get_poison_attrition_explosion_damage(get_total_attrition(), highest_mastery)
	
	## NOTE: This literally doesn't care if anyone will get hit at all
	var explosion_log_entry := PoisonExplosionCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"Async: Poison Explosion on Death"
	)
	CombatLog.register(explosion_log_entry)
	
	for entity in valid_targets:
		var damage_event := DamageEvent.new(
			null,
			entity,
			DamageAndDoT.DamageType.POISON,
			explosion_damage,
			DamageAndDoT.DamageTag.EFFECT
		)
		
		CombatSystem.inject_combat_event(damage_event)
	
	await EventBus.combat_event_queue_processing_finished
	
	var highest_hp_target : Entity = null
	for entity in valid_targets:
		if entity.current_state != Entity.State.ALIVE:
			continue
		
		if highest_hp_target == null or entity.get_current_hp() > highest_hp_target.get_current_hp():
			highest_hp_target = entity
	
	if highest_hp_target != null:
		var transfer_log_entry := PoisonTransferCombatLogEntry.new(
			CombatSystem.get_turn_counter(),
			self,
			"Async: Poison Transfer on Death",
			highest_hp_target,
			active_dots[DamageAndDoT.DoT.POISON].data.duplicate(true)
		)
		CombatLog.register(transfer_log_entry)
		
		DamageAndDoT.transfer_poison_damage_over_time(self, highest_hp_target)

func _trigger_shock_damage_on_action(cast_result : CastResult) -> void:
	var total_shock_damage := active_dots[DamageAndDoT.DoT.SHOCK].calculate_total_damage()
	var highest_potency := active_dots[DamageAndDoT.DoT.SHOCK].get_highest_potency()
	var shock_damage_on_action := DamageAndDoT.get_shock_damage_on_action(total_shock_damage, highest_potency, cast_result.ap_spent)
	var damage_event := DamageEvent.new(
		null,
		self,
		DamageAndDoT.DamageType.LIGHTNING,
		shock_damage_on_action,
		DamageAndDoT.DamageTag.EFFECT,
		true
	)
	
	var combat_log_entry := ShockConvulsionCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"H: Shock Convulsion",
		cast_result.ap_spent,
		DamageAndDoT.get_shock_damage_on_action_effectiveness(highest_potency)
	)
	CombatLog.register(combat_log_entry)
	
	CombatSystem.inject_combat_event(damage_event)

func _resolve_void() -> void:
	if void_instance == null:
		## No Void for now
		return
	
	var pending_slot := CombatLog.reserve_slot()
	
	void_instance.deal_damage(CombatSystem.get_the_draechen())
	
	var the_draechen := CombatSystem.get_the_draechen()
	var encounter_potency_and_mastery := CombatSystem.get_highest_enemy_potency_and_mastery()
	var void_tick_log_entry := VoidTickCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"E: Void Tick",
		get_current_void_damage(),
		void_instance.stacks,
		void_instance.turns_elapsed,
		get_total_attrition(),
		the_draechen.get_max_hp(), 
		the_draechen.get_total_max_shield(),
		the_draechen.get_potency(),
		the_draechen.get_mastery(),
		encounter_potency_and_mastery.potency,
		encounter_potency_and_mastery.mastery
	)
	CombatLog.fill_reserved_slot(pending_slot, void_tick_log_entry)
	
	void_instance.escalate()
	
	var void_escalate_log_entry := VoidEscalateCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"E: Void Escalation"
	)
	CombatLog.register(void_escalate_log_entry)

func apply_status_effect(effect : StatusEffect, caster : Entity, chosen_target : Entity) -> void:
	## NOTE: removal of status effect is either through expired or purged signals, which gets handled by StatusEffectManager automatically
	var instance := effect.duplicate(true)
	instance.set_owner(self)          # self is now correctly whoever get_attachment_entity picked
	instance.source = caster
	
	status_effect_manager.apply_status_effect(instance, caster, chosen_target)
	
	var combat_log_entry := StatusEffectAppliedCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		self,
		"Status Effect applied",
		instance
	)
	CombatLog.register(combat_log_entry)

func get_status_effects() -> Array[StatusEffect]:
	return status_effect_manager.get_status_effects().duplicate(true)

func execute_hooks(checkpoint : StatusEffectPriorityList.CheckpointType, context : CheckpointContext) -> void:
	## Public method to execute checkpoints from outside
	status_effect_manager.execute_effect_hooks(checkpoint, context)

func _resolve_status_effect_tick_down() -> void:
	status_effect_manager.tick_down(self)

func register_status_effect_hooks(status_effect : StatusEffect) -> void:
	if status_effect.is_observing(self):
		return
	
	# This is the problematic line, register_hooks is NOT idempotent, should not be called twice
	status_effect.register_hooks(status_effect_manager)
	status_effect.add_observation(self)

func remove_status_effect_hooks(status_effect : StatusEffect) -> void:
	status_effect_manager.remove_effect_hooks(status_effect)
	status_effect.remove_observation(self)

## ==================
## Buffs and debuffs
## ==================

func _recompute_all_stats() -> void:
	if current_state == State.ALIVE:
		current_hp = mini(current_hp, get_max_hp())
	else:
		## Dead people don't get hp bump, too bad
		current_hp = 0
	
	current_potency = get_potency()
	current_mastery = get_mastery()
	
	for i in range(DamageAndDoT.ELEMENT_COUNT):
		current_shields[i] = mini(current_shields[i], get_max_shield(i))

func apply_buff_and_debuff(buff_and_debuff : BuffAndDebuff, initial_stacks : int) -> void:
	var old_max_hp := get_max_hp()
	var old_max_shields := PackedInt64Array()
	old_max_shields.resize(DamageAndDoT.ELEMENT_COUNT)
	
	for i in DamageAndDoT.ELEMENT_COUNT:
		old_max_shields[i] = get_max_shield(i)
	
	var instance := buff_and_debuff.duplicate(true)
	instance.set_owner(self)
	instance.set_stacks(initial_stacks)
	buff_and_debuff_manager.add_buff_and_debuff(instance, self)
	
	# Grant positive effective Health increase. This amount is absolute
	if current_state == State.ALIVE:
		current_hp += maxi(0, get_max_hp() - old_max_hp)
	
	# Grant positive effective shield increases.
	for i in range(DamageAndDoT.ELEMENT_COUNT):
		current_shields[i] += maxi(0, get_max_shield(i) - old_max_shields[i])
	
	_recompute_all_stats()

func remove_buff_and_debuff(buff_and_debuff : BuffAndDebuff) -> void:
	buff_and_debuff_manager.remove_buff_and_debuff(buff_and_debuff)
	_recompute_all_stats()

func get_all_buff_and_debuffs() -> Array[BuffAndDebuff]:
	return buff_and_debuff_manager.get_all_buff_and_debuffs().duplicate(true)

func has_buff_and_debuff(buff_and_debuff : BuffAndDebuff) -> bool:
	return buff_and_debuff_manager.has_buff_and_debuff(buff_and_debuff)

func get_buff_and_debuff_summary() -> BuffAndDebuffSummary:
	return buff_and_debuff_manager.get_summary()

func get_final_damage_dealt_true_multiplicative() -> float:
	return buff_and_debuff_manager.compute_final_damage_dealt_multiplier()

func get_final_damage_received_true_multiplicative() -> float:
	return buff_and_debuff_manager.compute_final_damage_received_multiplier()

func _resolve_buff_and_debuff_tick_down() -> void:
	buff_and_debuff_manager.tick_down()
