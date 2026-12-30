extends Node

## CombatLogEntry playback speed, along with Entity Card's HP fluctuation and Death animation playback speed.
const DEFAULT_UI_PLAYBACK_DELAY := 0.15
const UI_PLAYBACK_DELAY_STEP := 0.05
var ui_playback_delay : float = DEFAULT_UI_PLAYBACK_DELAY:
	set(value):
		ui_playback_delay = clampf(value, 0.0, 1.0)

func set_ui_playback_delay(value : float) -> void:
	ui_playback_delay = value

## Buff and Debuff bar, as well as the details
const DEFAULT_BUFF_AND_DEBUFF_DISPLAY_PRECISION : int = 2
const MIN_BUFF_AND_DEBUFF_DISPLAY_PRECISION : int = 1
const MAX_BUFF_AND_DEBUFF_DISPLAY_PRECISION : int = 6
var buff_and_debuff_display_fixed_precision : bool = false
var buff_and_debuff_display_precision : int = DEFAULT_BUFF_AND_DEBUFF_DISPLAY_PRECISION:
	set(value):
		buff_and_debuff_display_precision = clampi(
			value, 
			MIN_BUFF_AND_DEBUFF_DISPLAY_PRECISION, 
			MAX_BUFF_AND_DEBUFF_DISPLAY_PRECISION
		)

func set_buff_and_debuff_fixed_precision(enable : bool) -> void:
	buff_and_debuff_display_fixed_precision = enable

func set_buff_and_debuff_display_precision(value : int) -> void:
	buff_and_debuff_display_precision = value

## Use Utility AI, disable to test manually
var use_utility_ai : bool = false
func set_utility_ai(enable : bool) -> void:
	use_utility_ai = enable
