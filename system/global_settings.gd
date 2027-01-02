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
const DEFAULT_DISPLAY_PRECISION : int = 2
const MIN_DISPLAY_PRECISION : int = 1
const MAX_DISPLAY_PRECISION : int = 6
var display_fixed_precision : bool = false
var display_precision : int = DEFAULT_DISPLAY_PRECISION:
	set(value):
		display_precision = clampi(
			value, 
			MIN_DISPLAY_PRECISION, 
			MAX_DISPLAY_PRECISION
		)

func set_fixed_precision(enable : bool) -> void:
	display_fixed_precision = enable

func set_display_precision(value : int) -> void:
	display_precision = value

## Use Utility AI, disable to test manually
var use_utility_ai : bool = false
func set_utility_ai(enable : bool) -> void:
	use_utility_ai = enable
