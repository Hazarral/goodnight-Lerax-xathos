class_name PostCastSuccessContext
extends CheckpointContext

var ap_spent : int
var cooldown : int

func _init(p_entity : Entity, p_ap_spent : int, p_cooldown : int) -> void:
	super(p_entity)
	ap_spent = p_ap_spent
	cooldown = p_cooldown
