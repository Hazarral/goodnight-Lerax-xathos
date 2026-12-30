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
var buff_and_debuff_display_fixed_precision : bool = false
var buff_and_debuff_display_precision : int = 2:
	set(value):
		buff_and_debuff_display_precision = clampi(value, 1, 4)

## Use Utility AI, disable to test manually
var use_utility_ai : bool = false
func enable_utility_ai() -> void:
	use_utility_ai = true

func disable_utility_ai() -> void:
	use_utility_ai = false
