class_name BuffAndDebuff
extends Resource

@export var buff_and_debuff_name : StringName = ""

@export_group("Duration and stacking")
@export_range(1, 999, 1, "or_greater") var duration : int = 1
@export var is_permanent : bool = false
## max_stacks = 1 means non-stackable semantically
@export_range(1, 999, 1, "or_greater") var max_stacks : int = 1
@export var has_unlimited_stacking : bool = false

## Health
@export_group("Health")
@export var health_additive : float = 0.0
@export var health_additive_multiplicative : float = 0.0
@export var health_true_multiplicative : float = 1.0
@export_group("Shields Additive")
@export var fire_shield_additive : float = 0.0
@export var water_shield_additive : float = 0.0
@export var wind_shield_additive : float = 0.0
@export var poison_shield_additive : float = 0.0
@export var lightning_shield_additive : float = 0.0
@export var physical_shield_additive : float = 0.0
@export var earth_shield_additive : float = 0.0
@export var ice_shield_additive : float = 0.0

@export_group("Shields Additive Multiplicative")
@export var fire_shield_additive_multiplicative : float = 0.0
@export var water_shield_additive_multiplicative : float = 0.0
@export var wind_shield_additive_multiplicative : float = 0.0
@export var poison_shield_additive_multiplicative : float = 0.0
@export var lightning_shield_additive_multiplicative : float = 0.0
@export var physical_shield_additive_multiplicative : float = 0.0
@export var earth_shield_additive_multiplicative : float = 0.0
@export var ice_shield_additive_multiplicative : float = 0.0

@export_group("Shields True Multiplicative")
@export var fire_shield_true_multiplicative : float = 1.0
@export var water_shield_true_multiplicative : float = 1.0
@export var wind_shield_true_multiplicative : float = 1.0
@export var poison_shield_true_multiplicative : float = 1.0
@export var lightning_shield_true_multiplicative : float = 1.0
@export var physical_shield_true_multiplicative : float = 1.0
@export var earth_shield_true_multiplicative : float = 1.0
@export var ice_shield_true_multiplicative : float = 1.0

## Potency
@export_group("Potency")
@export var potency_additive : float = 0.0
@export var potency_additive_multiplicative : float = 0.0
@export var potency_true_multiplicative : float = 1.0

## Mastery
@export_group("Mastery")
@export var mastery_additive : float = 0.0
@export var mastery_additive_multiplicative : float = 0.0
@export var mastery_true_multiplicative : float = 1.0

## Damage dealt and received
@export_group("Final damage dealt and received")
@export var final_damage_dealt_true_multiplicative : float = 1.0
@export var final_damage_received_true_multiplicative : float = 1.0

var stacks : int = 1
var owner : Entity
signal buff_and_debuff_expired(buff_and_debuff : BuffAndDebuff)

func clear() -> void:
	owner = null

func add_stacks(amount : int) -> bool:
	if amount <= 0:
		push_error("add_stacks(amount) has a non-positive amount %d" % amount)
		return false
	
	if has_unlimited_stacking:
		stacks += amount
		return true
	
	if stacks >= max_stacks:
		## No error logging, this is usual, stacks already at max capacity
		return false
	
	stacks = mini(stacks + amount, max_stacks)
	return true

func set_stacks(initial_amount : int) -> void:
	if initial_amount <= 0:
		push_error("set_stacks(initial_amount) has a non-positive amount %d" % initial_amount)
		return
	
	if not has_unlimited_stacking and initial_amount > max_stacks:
		push_error("set_stacks(initial_amount) has initial amount %d > max stacks %d" % [initial_amount, max_stacks])
		return
	
	stacks = initial_amount

func get_stacks() -> int:
	return stacks

func get_max_stacks() -> int:
	if has_unlimited_stacking:
		return -1
	
	return max_stacks

func get_packed_shields_additive() -> PackedFloat32Array:
	return _pack_shields([
		fire_shield_additive, water_shield_additive, wind_shield_additive, poison_shield_additive,
		lightning_shield_additive, physical_shield_additive, earth_shield_additive, ice_shield_additive
	])

func get_packed_shields_additive_multiplicative() -> PackedFloat32Array:
	return _pack_shields([
		fire_shield_additive_multiplicative, water_shield_additive_multiplicative,
		wind_shield_additive_multiplicative, poison_shield_additive_multiplicative,
		lightning_shield_additive_multiplicative, physical_shield_additive_multiplicative,
		earth_shield_additive_multiplicative, ice_shield_additive_multiplicative
	])

func get_packed_shields_true_multiplicative() -> PackedFloat32Array:
	return _pack_shields([
		fire_shield_true_multiplicative, water_shield_true_multiplicative,
		wind_shield_true_multiplicative, poison_shield_true_multiplicative,
		lightning_shield_true_multiplicative, physical_shield_true_multiplicative,
		earth_shield_true_multiplicative, ice_shield_true_multiplicative
	])

func _pack_shields(values : Array[float]) -> PackedFloat32Array:
	var packed := PackedFloat32Array()
	packed.resize(DamageAndDoT.ELEMENT_COUNT)
	
	for i in range(DamageAndDoT.ELEMENT_COUNT):
		var damage_type := i as DamageAndDoT.DamageType
		packed[damage_type] = values[i]
	
	return packed

func get_shield_additive(index : int) -> float:
	match index:
		DamageAndDoT.DamageType.FIRE: return fire_shield_additive
		DamageAndDoT.DamageType.WATER: return water_shield_additive
		DamageAndDoT.DamageType.WIND: return wind_shield_additive
		DamageAndDoT.DamageType.POISON: return poison_shield_additive
		DamageAndDoT.DamageType.LIGHTNING: return lightning_shield_additive
		DamageAndDoT.DamageType.PHYSICAL: return physical_shield_additive
		DamageAndDoT.DamageType.EARTH: return earth_shield_additive
		DamageAndDoT.DamageType.ICE: return ice_shield_additive
	return 0.0

func get_shield_additive_multiplicative(index : int) -> float:
	match index:
		DamageAndDoT.DamageType.FIRE: return fire_shield_additive_multiplicative
		DamageAndDoT.DamageType.WATER: return water_shield_additive_multiplicative
		DamageAndDoT.DamageType.WIND: return wind_shield_additive_multiplicative
		DamageAndDoT.DamageType.POISON: return poison_shield_additive_multiplicative
		DamageAndDoT.DamageType.LIGHTNING: return lightning_shield_additive_multiplicative
		DamageAndDoT.DamageType.PHYSICAL: return physical_shield_additive_multiplicative
		DamageAndDoT.DamageType.EARTH: return earth_shield_additive_multiplicative
		DamageAndDoT.DamageType.ICE: return ice_shield_additive_multiplicative
	return 0.0

func get_shield_true_multiplicative(index : int) -> float:
	match index:
		DamageAndDoT.DamageType.FIRE: return fire_shield_true_multiplicative
		DamageAndDoT.DamageType.WATER: return water_shield_true_multiplicative
		DamageAndDoT.DamageType.WIND: return wind_shield_true_multiplicative
		DamageAndDoT.DamageType.POISON: return poison_shield_true_multiplicative
		DamageAndDoT.DamageType.LIGHTNING: return lightning_shield_true_multiplicative
		DamageAndDoT.DamageType.PHYSICAL: return physical_shield_true_multiplicative
		DamageAndDoT.DamageType.EARTH: return earth_shield_true_multiplicative
		DamageAndDoT.DamageType.ICE: return ice_shield_true_multiplicative
	return 1.0

func tick_down() -> void:
	if is_permanent:
		return
	
	duration -= 1
	if duration <= 0:
		expire()

func expire() -> void:
	buff_and_debuff_expired.emit(self)

func set_owner(entity : Entity) -> void:
	owner = entity

func has_health_modifications() -> bool:
	return not (
		is_zero_approx(health_additive) and
		is_zero_approx(health_additive_multiplicative) and
		is_equal_approx(health_true_multiplicative, 1.0)
	)

func has_shield_modifications(damage_type : DamageAndDoT.DamageType) -> bool:
	return not (
		is_zero_approx(get_shield_additive(damage_type)) and
		is_zero_approx(get_shield_additive_multiplicative(damage_type)) and
		is_equal_approx(get_shield_true_multiplicative(damage_type), 1.0)
	)

func has_potency_modifications() -> bool:
	return not (
		is_zero_approx(potency_additive) and
		is_zero_approx(potency_additive_multiplicative) and
		is_equal_approx(potency_true_multiplicative, 1.0)
	)

func has_mastery_modifications() -> bool:
	return not (
		is_zero_approx(mastery_additive) and
		is_zero_approx(mastery_additive_multiplicative) and
		is_equal_approx(mastery_true_multiplicative, 1.0)
	)

func has_final_damage_dealt_modifications() -> bool:
	return not is_equal_approx(final_damage_dealt_true_multiplicative, 1.0)

func has_final_damage_received_modifications() -> bool:
	return not is_equal_approx(final_damage_received_true_multiplicative, 1.0)

func is_same_buff_and_debuff(other : BuffAndDebuff) -> bool:
	return buff_and_debuff_name == other.buff_and_debuff_name
