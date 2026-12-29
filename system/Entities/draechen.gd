class_name Draechen
extends Entity

var is_god_mode : bool = false

func toggle_godmode() -> void:
	is_god_mode = not is_god_mode
	print("Implement god mode later, please. Godmode = %s" % is_god_mode)
