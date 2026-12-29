@abstract class_name StatusEffect
extends Resource

@export var effect_name : String
@export_range(1, 999, 1, "or_greater") var default_duration : int = 1
@export var is_permanent : bool
@export_multiline var description : String

var owner : Entity						# who the effect lives on - ticks, gets cleansed, shows in their status bar
var source : Entity						# who caused/casts it - Potency/Mastery source, authority for resolution

enum ObservedEntityType {
	SELF,	# Refer to owner, not source
	PLAYERS,
	PLAYERS_EXCLUDE_SELF,
	ENEMIES,
	ENEMIES_EXCLUDE_SELF,
	ALL,
	ALL_EXCLUDE_SELF
}
@export var observed_entity_type : ObservedEntityType = ObservedEntityType.SELF
var observed_entities : Array[Entity] = []

var _is_expired := false

## Only used if is_permanent == false
var duration : int

## Hard-coded per subclass: which checkpoints this effect hooks.
## Set once in _init, never mutated
## at runtime by the hook manager or anything else.
var registered_checkpoints : Array[StatusEffectPriorityList.CheckpointType] = []
signal status_expired(status_effect : StatusEffect)
signal status_purged(status_effect : StatusEffect)

@abstract func register_hooks(manager : StatusEffectManager) -> void

## This API is a bit weird...it sets the duration, but can also reset
func reset_duration() -> void:
	duration = default_duration

func clear() -> void:
	owner = null
	source = null
	observed_entities.clear()

func get_description() -> String:
	return description

func tick_down() -> void:
	if is_permanent or _is_expired:
		return
	
	duration -= 1
	if duration <= 0:
		_is_expired = true
		_expire()

func _expire() -> void:
	status_expired.emit(self)

func _purged() -> void:
	status_purged.emit(self)

# What happens on application, given target and caster
func on_applied(_target : Entity, _caster : Entity) -> void:
	pass

# Should this effect attach to caster, or target?
func attaches_to_caster() -> bool:
	return false

# Filter if this entity should be observed
func observes(entity : Entity) -> bool:
	match observed_entity_type:
		ObservedEntityType.SELF:
			return entity == owner
		ObservedEntityType.PLAYERS:
			return entity.is_player_faction()
		ObservedEntityType.PLAYERS_EXCLUDE_SELF:
			return entity.is_player_faction() and entity != owner 
		ObservedEntityType.ENEMIES:
			return !entity.is_player_faction()
		ObservedEntityType.ENEMIES_EXCLUDE_SELF:
			return !entity.is_player_faction() and entity != owner
		ObservedEntityType.ALL:
			return true
		ObservedEntityType.ALL_EXCLUDE_SELF:
			return entity != owner
		_:
			return false

## The functions below are called by entity
func is_observing(entity : Entity) -> bool:
	return observed_entities.has(entity)	

func add_observation(entity : Entity) -> void:
	if not is_observing(entity):
		observed_entities.append(entity)

func remove_observation(entity : Entity) -> void:
	observed_entities.erase(entity)

func set_owner(entity : Entity) -> void:
	owner = entity
