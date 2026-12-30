class_name BuffAndDebuffManager
extends RefCounted

var all_buffs_and_debuffs : Array[BuffAndDebuff]

func clear() -> void:
	for buff_and_debuff in all_buffs_and_debuffs:
		buff_and_debuff.clear()
	all_buffs_and_debuffs.clear()

func get_all_buff_and_debuffs() -> Array[BuffAndDebuff]:
	return all_buffs_and_debuffs

func add_buff_and_debuff(buff_and_debuff : BuffAndDebuff, owner : Entity) -> void:
	var matching_buff_and_debuff : BuffAndDebuff = null
	
	for existing_buff_and_debuff in all_buffs_and_debuffs:
		if existing_buff_and_debuff.is_same_buff_and_debuff(buff_and_debuff):
			matching_buff_and_debuff = existing_buff_and_debuff
			break
	
	if matching_buff_and_debuff == null:
		## New buff and debuff
		var stacks := buff_and_debuff.get_stacks()
		all_buffs_and_debuffs.append(buff_and_debuff)
		buff_and_debuff.buff_and_debuff_expired.connect(owner.remove_buff_and_debuff)
		print("Applied buff and debuff: name = %s, stacks = %d, max stacks = %d, duration %d, permanent = %s" % [
			buff_and_debuff.buff_and_debuff_name,
			stacks, 
			buff_and_debuff.get_max_stacks(),
			buff_and_debuff.duration, 
			buff_and_debuff.is_permanent
			]
		)
		var combat_log_entry := BuffAndDebuffAppliedCombatLogEntry.new(
			CombatSystem.get_turn_counter(),
			owner,
			"Buff and Debuff applied",
			buff_and_debuff,
			stacks
		)
		CombatLog.register(combat_log_entry)
		return
	
	## Existing buff and debuff, just add stacks
	var old_stacks := matching_buff_and_debuff.get_stacks()
	if matching_buff_and_debuff.add_stacks(buff_and_debuff.get_stacks()):
		var added_stacks := matching_buff_and_debuff.get_stacks() - old_stacks
		
		print(
			"Added buff and debuff stacks: %s + %d stack%s" % [
				buff_and_debuff.buff_and_debuff_name, 
				added_stacks, 
				DisplayUtility.plural_ending(added_stacks)
			]
		)
		var combat_log_entry := BuffAndDebuffAppliedCombatLogEntry.new(
			CombatSystem.get_turn_counter(),
			owner,
			"Buff and Debuff refreshed successfully",
			buff_and_debuff,
			added_stacks
		)
		CombatLog.register(combat_log_entry)

func remove_buff_and_debuff(buff_and_debuff : BuffAndDebuff) -> void:
	if not all_buffs_and_debuffs.has(buff_and_debuff):
		return
	
	all_buffs_and_debuffs.erase(buff_and_debuff)
	var combat_log_entry := BuffAndDebuffRemovedCombatLogEntry.new(
		CombatSystem.get_turn_counter(),
		buff_and_debuff.owner,
		"Buff and Debuff removed",
		buff_and_debuff
	)
	CombatLog.register(combat_log_entry)

func has_buff_and_debuff(buff_and_debuff : BuffAndDebuff) -> bool:
	for instance in all_buffs_and_debuffs:
		if instance.is_same_buff_and_debuff(buff_and_debuff):
			return true
	
	return false

func tick_down() -> void:
	## Reversed traversal is simpler
	for i in range(all_buffs_and_debuffs.size() - 1, -1, -1):
		all_buffs_and_debuffs[i].tick_down()

func compute_health(base : float) -> float:
	var additive_sum := 0.0
	var additive_multiplicative_sum := 0.0
	var true_multiplicative_product := 1.0

	for buff_and_debuff in all_buffs_and_debuffs:
		var stacks := buff_and_debuff.get_stacks()
		additive_sum += (buff_and_debuff.health_additive * stacks)
		additive_multiplicative_sum += (buff_and_debuff.health_additive_multiplicative * stacks)
		true_multiplicative_product *= pow(buff_and_debuff.health_true_multiplicative, stacks)

	return (base + additive_sum) * (1.0 + additive_multiplicative_sum) * true_multiplicative_product

func compute_shield(index : int, base : float) -> float:
	var additive_sum := 0.0
	var additive_multiplicative_sum := 0.0
	var true_multiplicative_product := 1.0
	
	for buff_and_debuff in all_buffs_and_debuffs:
		var stacks := buff_and_debuff.get_stacks()
		additive_sum += (buff_and_debuff.get_shield_additive(index) * stacks)
		additive_multiplicative_sum += (buff_and_debuff.get_shield_additive_multiplicative(index) * stacks)
		true_multiplicative_product *= pow(buff_and_debuff.get_shield_true_multiplicative(index), stacks)
	
	return (base + additive_sum) * (1.0 + additive_multiplicative_sum) * true_multiplicative_product

func compute_potency(base : float) -> float:
	var additive_sum := 0.0
	var additive_multiplicative_sum := 0.0
	var true_multiplicative_product := 1.0
	
	for buff_and_debuff in all_buffs_and_debuffs:
		var stacks := buff_and_debuff.get_stacks()
		additive_sum += (buff_and_debuff.potency_additive * stacks)
		additive_multiplicative_sum += (buff_and_debuff.potency_additive_multiplicative * stacks)
		true_multiplicative_product *= pow(buff_and_debuff.potency_true_multiplicative, stacks)
	
	return (base + additive_sum) * (1.0 + additive_multiplicative_sum) * true_multiplicative_product
	
func compute_mastery(base : float) -> float:
	var additive_sum := 0.0
	var additive_multiplicative_sum := 0.0
	var true_multiplicative_product := 1.0
	
	for buff_and_debuff in all_buffs_and_debuffs:
		var stacks := buff_and_debuff.get_stacks()
		additive_sum += (buff_and_debuff.mastery_additive * stacks)
		additive_multiplicative_sum += (buff_and_debuff.mastery_additive_multiplicative * stacks)
		true_multiplicative_product *= pow(buff_and_debuff.mastery_true_multiplicative, stacks)
	
	return (base + additive_sum) * (1.0 + additive_multiplicative_sum) * true_multiplicative_product

func compute_final_damage_dealt_multiplier() -> float:
	var result := 1.0
	for buff_and_debuff in all_buffs_and_debuffs:
		result *= pow(buff_and_debuff.final_damage_dealt_true_multiplicative, buff_and_debuff.get_stacks())
	
	return result

func compute_final_damage_received_multiplier() -> float:
	var result := 1.0
	for buff_and_debuff in all_buffs_and_debuffs:
		result *= pow(buff_and_debuff.final_damage_received_true_multiplicative, buff_and_debuff.get_stacks())
	
	return result

func get_contributors_health() -> Array[BuffAndDebuff]:
	return all_buffs_and_debuffs.filter(
		func(buff_and_debuff : BuffAndDebuff): 
			return buff_and_debuff.has_health_modifications()
	)

func get_contributors_shield(damage_type : DamageAndDoT.DamageType) -> Array[BuffAndDebuff]:
	return all_buffs_and_debuffs.filter(
		func(buff_and_debuff : BuffAndDebuff): 
			return buff_and_debuff.has_shield_modifications(damage_type)
	)

func get_contributors_potency() -> Array[BuffAndDebuff]:
	return all_buffs_and_debuffs.filter(
		func(buff_and_debuff : BuffAndDebuff): 
			return buff_and_debuff.has_potency_modifications()
	)

func get_contributors_mastery() -> Array[BuffAndDebuff]:
	return all_buffs_and_debuffs.filter(
		func(buff_and_debuff : BuffAndDebuff): 
			return buff_and_debuff.has_mastery_modifications()
	)

func get_contributors_final_damage_dealt() -> Array[BuffAndDebuff]:
	return all_buffs_and_debuffs.filter(
		func(buff_and_debuff : BuffAndDebuff): 
			return buff_and_debuff.has_final_damage_dealt_modifications()
	)

func get_contributors_final_damage_received() -> Array[BuffAndDebuff]:
	return all_buffs_and_debuffs.filter(
		func(buff_and_debuff : BuffAndDebuff): 
			return buff_and_debuff.has_final_damage_received_modifications()
	)

func get_summary() -> BuffAndDebuffSummary:
	# Health
	var health_additive : float = 0.0
	var health_additive_multiplicative : float = 0.0
	var health_true_multiplicative : float = 1.0

	## Shields (one entry per shield slot)
	var shields_additive := PackedFloat32Array()
	shields_additive.resize(DamageAndDoT.ELEMENT_COUNT)
	
	var shields_additive_multiplicative := PackedFloat32Array()
	shields_additive_multiplicative.resize(DamageAndDoT.ELEMENT_COUNT)
	
	var shields_true_multiplicative := PackedFloat32Array()  # running products
	shields_true_multiplicative.resize(DamageAndDoT.ELEMENT_COUNT)
	shields_true_multiplicative.fill(1.0)

	## Potency
	var potency_additive : float = 0.0
	var potency_additive_multiplicative : float = 0.0
	var potency_true_multiplicative : float = 1.0

	## Mastery
	var mastery_additive : float = 0.0
	var mastery_additive_multiplicative : float = 0.0
	var mastery_true_multiplicative : float = 1.0

	## Damage dealt and received
	var final_damage_dealt_true_multiplicative : float = 1.0
	var final_damage_received_true_multiplicative : float = 1.0
	
	for buff_and_debuff in all_buffs_and_debuffs:
		var stacks := buff_and_debuff.get_stacks()
		
		health_additive += (buff_and_debuff.health_additive * stacks)
		health_additive_multiplicative += (buff_and_debuff.health_additive_multiplicative * stacks)
		health_true_multiplicative *= pow(buff_and_debuff.health_true_multiplicative, stacks) 
		
		var add := buff_and_debuff.get_packed_shields_additive()
		var add_mult := buff_and_debuff.get_packed_shields_additive_multiplicative()
		var true_mult := buff_and_debuff.get_packed_shields_true_multiplicative()
		for i in DamageAndDoT.ELEMENT_COUNT:
			shields_additive[i] += (add[i] * stacks)
			shields_additive_multiplicative[i] += (add_mult[i] * stacks)
			shields_true_multiplicative[i] *= pow(true_mult[i], stacks)
		
		potency_additive += (buff_and_debuff.potency_additive * stacks)
		potency_additive_multiplicative += (buff_and_debuff.potency_additive_multiplicative * stacks)
		potency_true_multiplicative *= pow(buff_and_debuff.potency_true_multiplicative, stacks)
		
		mastery_additive += (buff_and_debuff.mastery_additive * stacks)
		mastery_additive_multiplicative += (buff_and_debuff.mastery_additive_multiplicative * stacks)
		mastery_true_multiplicative *= pow(buff_and_debuff.mastery_true_multiplicative, stacks)
		
		final_damage_dealt_true_multiplicative *= pow(buff_and_debuff.final_damage_dealt_true_multiplicative, stacks)
		final_damage_received_true_multiplicative *= pow(buff_and_debuff.final_damage_received_true_multiplicative, stacks)
	
	return BuffAndDebuffSummary.new(
		health_additive,
		health_additive_multiplicative,
		health_true_multiplicative,
		shields_additive,
		shields_additive_multiplicative,
		shields_true_multiplicative,
		potency_additive,
		potency_additive_multiplicative,
		potency_true_multiplicative,
		mastery_additive,
		mastery_additive_multiplicative,
		mastery_true_multiplicative,
		final_damage_dealt_true_multiplicative,
		final_damage_received_true_multiplicative
	)	
