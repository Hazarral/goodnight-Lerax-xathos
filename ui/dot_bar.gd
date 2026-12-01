class_name DoTBar
extends PanelContainer

@onready var dot_header := $VBoxContainer/HBoxContainer/DoTHeader
@onready var details_label := $VBoxContainer/Details

var entity : Entity
var dot_instance_array : DoTInstanceArray

const HEADER_TEXT_FRONT := "[color=%s]%s[/color]"
const SHIELD_PRESENT_TEXT_PART := " -> [color=%s]%s Shield[/color]"
const HEADER_TEXT_BACK := ", %d Damage, %d Attrition, %d Turn%s left, %d Instance%s"

## DoT Specific details
const BURN_STAGE_DETAIL := " (x%.1f)"
const CURRENT_ECHO_EFFECTIVENESS_DETAIL := " (%.2f%% Echo)"
const WIND_SHEAR_SPREAD_EFFECTIVENESS_DETAIL := " (%.2f%% Spread)"
const WIND_SHEAR_BLAST_DETAIL := " (%d Targets Afflicted | %.2f%% Blast = %d Damage)"
const POISON_EXPLOSION_EFFECTIVENESS_DETAIL := " (%.2f%% Total Attrition | %d Damage on death)"
const SHOCK_EFFECTIVENESS_DETAIL := " (%.2f%% | %d Convulsion per AP spent)"
const BLEED_HEALING_REDUCTION_EFFECTIVENESS_DETAIL := " (%.2f%% Healing reduced, "
const BLEED_ANTI_HEAL_DAMAGE_DETAIL := "%.2f%% Healing + %d Rupture on heal)"
const CRUMBLE_SPLASH_EFFECTIVENESS_DETAIL := " (%.2f%% | %d Splash to non-Earth Shields)"
const FROSTBITE_DETAIL:= " (Shatter 50% (100% if Ice) Max Shield as Damage to Health on Shield Break)"

const DETAIL_LINE_TEXT := "> %s, %.2f Base Damage, %.2f Attrition, %d Stack%s, %d Turn%s"


func setup(p_entity : Entity, p_dot_instance_array : DoTInstanceArray) -> void:
	entity = p_entity
	dot_instance_array = p_dot_instance_array
	details_label.visible = false

func render() -> void:	
	var dot_type := dot_instance_array.get_dot_type()
	var damage_type := DamageAndDoT.get_damage_type(dot_type)
	dot_header.text = HEADER_TEXT_FRONT % [
		DamageAndDoT.get_damage_color_hex(damage_type),
		DamageAndDoT.get_damage_over_time_name(dot_type)
	]
	if entity.has_shield(damage_type):
		dot_header.text += SHIELD_PRESENT_TEXT_PART % [
			DamageAndDoT.get_damage_color_hex(damage_type),
			DamageAndDoT.get_damage_type_name(damage_type)
		]
	
	var damage_received_multiplier := entity.get_final_damage_received_true_multiplicative()
	var highest_duration := dot_instance_array.get_highest_duration()
	var instance_count := dot_instance_array.get_instance_count()
	dot_header.text += HEADER_TEXT_BACK % [
		_get_real_damage_received(dot_instance_array.calculate_total_damage(), damage_received_multiplier),
		ceili(dot_instance_array.calculate_total_attrition()),
		highest_duration,
		"s" if highest_duration != 1 else "",
		instance_count,
		"s" if instance_count != 1 else ""
	]
	
	_add_special_effect_detail_to_header(dot_instance_array)
	
	details_label.text = ""
	for instance in dot_instance_array.data:
		details_label.text += DETAIL_LINE_TEXT % [
			instance.source.template.entity_name,
			instance.base_damage,
			instance.calculate_attrition(),
			instance.stacks,
			"s" if instance.stacks != 1 else "",
			instance.duration,
			"s" if instance.duration != 1 else ""
		]
		
		if instance is BurnInstance:
			details_label.text += BURN_STAGE_DETAIL % instance.get_burn_multiplier()
		
		
		details_label.text += "\n"

static func _get_real_damage_received(amount : float, damage_received_multiplier : float) -> int:
	return ceili(amount * damage_received_multiplier - Entity.EPSILON)

func _add_special_effect_detail_to_header(instance_array : DoTInstanceArray) -> void:
	var dot_type := instance_array.get_dot_type()
	var highest_potency := instance_array.get_highest_potency()
	var highest_mastery := instance_array.get_highest_mastery()
	var all_stacks_count := instance_array.get_all_stacks_count()
	var damage_received_multiplier := entity.get_final_damage_received_true_multiplicative()
	var bonus_text := ""
	match dot_type:
		DamageAndDoT.DoT.BURN:
			pass
		DamageAndDoT.DoT.CURRENT:
			bonus_text = CURRENT_ECHO_EFFECTIVENESS_DETAIL % DamageAndDoT.get_current_echo_effectiveness(highest_mastery, true)
		DamageAndDoT.DoT.WIND_SHEAR:
			var afflicted_count := DamageAndDoT.get_wind_shear_special_effect_targets(entity, entity.is_player_faction()).size() + 1
			var raw_damage := DamageAndDoT.get_wind_shear_blast_damage(instance_array.calculate_total_damage(), highest_potency, afflicted_count)
			bonus_text = WIND_SHEAR_SPREAD_EFFECTIVENESS_DETAIL % DamageAndDoT.get_wind_shear_spread_effectiveess(highest_mastery, true)
			bonus_text += WIND_SHEAR_BLAST_DETAIL % [
				afflicted_count,
				DamageAndDoT.get_wind_shear_blast_effectiveness(highest_potency, afflicted_count, true),
				_get_real_damage_received(raw_damage, damage_received_multiplier)
			]
		DamageAndDoT.DoT.POISON:
			var total_attrition := entity.get_total_attrition()
			var raw_damage := DamageAndDoT.get_poison_attrition_explosion_damage(total_attrition, highest_mastery)
			bonus_text = POISON_EXPLOSION_EFFECTIVENESS_DETAIL % [
				DamageAndDoT.get_poison_attrition_explosion_effectiveness(highest_mastery, true),
				_get_real_damage_received(raw_damage, damage_received_multiplier)
			]
		DamageAndDoT.DoT.SHOCK:
			var total_shock_damage := entity.active_dots[DamageAndDoT.DoT.SHOCK].calculate_total_damage()
			var raw_damage := DamageAndDoT.get_shock_damage_on_action(total_shock_damage, highest_potency, 1)
			bonus_text = SHOCK_EFFECTIVENESS_DETAIL % [
				DamageAndDoT.get_shock_damage_on_action_effectiveness(highest_potency, true),
				_get_real_damage_received(raw_damage, damage_received_multiplier)
			]
		DamageAndDoT.DoT.BLEED:
			var healing_reduction_percent := DamageAndDoT.get_bleed_healing_reduction(highest_mastery, true)
			var raw_damage := DamageAndDoT.get_bleed_anti_heal_flat_damage_bonus(highest_potency, all_stacks_count)
			bonus_text = BLEED_HEALING_REDUCTION_EFFECTIVENESS_DETAIL % minf(100.0, healing_reduction_percent)
			bonus_text += BLEED_ANTI_HEAL_DAMAGE_DETAIL % [
				healing_reduction_percent,
				_get_real_damage_received(raw_damage, damage_received_multiplier)
			]
		DamageAndDoT.DoT.CRUMBLE:
			var total_crumble_damage := entity.active_dots[DamageAndDoT.DoT.CRUMBLE].calculate_total_damage()
			var raw_damage := DamageAndDoT.get_crumble_splash_damage(total_crumble_damage, highest_potency)
			bonus_text = CRUMBLE_SPLASH_EFFECTIVENESS_DETAIL % [
				DamageAndDoT.get_crumble_splash_effectiveness(highest_potency, true),
				_get_real_damage_received(raw_damage, damage_received_multiplier)
			]
		DamageAndDoT.DoT.FROSTBITE:
			bonus_text = FROSTBITE_DETAIL
	
	dot_header.text += bonus_text

func _on_dropdown_button_pressed() -> void:
	# "XOR with 1" trick
	details_label.visible = not details_label.visible
