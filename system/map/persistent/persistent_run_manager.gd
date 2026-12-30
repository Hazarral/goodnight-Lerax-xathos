extends Node

const STARTING_TTL_DAYS := 7
const HOURS_PER_DAY := 36

## Time To Live (TTL), units in hours (h)
var time_to_live : int = 0

const TIME_TO_LIVE_TEXT := "%d Hour%s"

## TODO: Future stuff below

## The global buff and debuff pool for the entire party
var buff_and_debuff_pool : Array[BuffAndDebuff] = []

## The Draechen is separately tracked
var draechen : Draechen = null

## The list of all extra actions the Draechen has learnt this run
var extra_learnt_actions : Array[Action] = []

## Persistent state of all recruits
var recruited_members : Array[Entity] = []

## Current party that is being used
var current_party : Array[Entity] = []

# This includes Draechen, so Draechen + 5 recruits
const MAX_PARTY_SIZE := 6

## What world are we currently in? The Primordial Void is a placeholder, not a real world
var current_world : World.Origin = World.Origin.THE_PRIMORDIAL_VOID

## What worlds have we visited?
var visited_worlds : Dictionary[World.Origin, bool] = {}

## This world is the nth visited world using 0-based
var current_visit_index : int = 0

## How many nodes have been completed
var completed_nodes := PackedInt32Array()

## Current enemy magnification, base is 100%
var magnification : float = 1.0

## Magnification increase per completed node, indexed by world visit order
const PER_NODE_MAGNIFICATION_INCREASE := [
	0.01, 0.02, 0.03, 
	0.04, 0.05, 0.06, 
	0.07, 0.08, 0.09
]

## Magnification increase per final boss of each world, only 8 because defeating Lerax-Xathos will not increase anything
const PER_FINAL_BOSS_MAGNIFICATION_INCREASE := [
	0.05, 0.1, 0.15, 
	0.2, 0.25, 0.3, 
	0.35, 0.4
]

## Permanent stacking buffs
# I don't know where to put this yet, but it is persistent and must retain through fights
var zarith_the_sun_shall_rise_stacks : int = 0

func init_run() -> void:
	_init_time_to_live()
	_init_buff_and_debuff_pool()
	_init_draechen()
	_init_extra_learnt_actions()
	_init_recruited_members()
	_init_current_party()
	_init_world_progression()
	_init_visited_worlds()
	_init_completed_nodes()
	_init_magnification()

func _init_time_to_live() -> void:
	time_to_live = STARTING_TTL_DAYS * HOURS_PER_DAY

func _init_buff_and_debuff_pool() -> void:
	buff_and_debuff_pool.clear()

func _init_draechen() -> void:
	draechen = null
	##TODO: Implement Draechen with special starting passives/bonuses

func _init_extra_learnt_actions() -> void:
	extra_learnt_actions.clear()

func _init_recruited_members() -> void:
	recruited_members.clear()

func _init_current_party() -> void:
	current_party.clear()
	current_party.resize(MAX_PARTY_SIZE)
	current_party[0] = draechen

func _init_world_progression() -> void:
	current_world = World.Origin.THE_PRIMORDIAL_VOID
	current_visit_index = 0

func _init_visited_worlds() -> void:
	visited_worlds.clear()
	for world in World.Origin.values():
		visited_worlds[world] = false

func _init_completed_nodes() -> void:
	completed_nodes.resize(World.PLAYABLE_WORLD_COUNT)
	completed_nodes.fill(0)

func _init_magnification() -> void:
	magnification = 1.0

func add_time_to_live(value : int) -> bool:
	if value <= 0:
		push_error("add_time_to_live(value : int) received a non-positive value: %d" % value)
		return false
	
	time_to_live += value
	return true

func reduce_time_to_live(value : int) -> bool:
	if value <= 0:
		push_error("reduce_time_to_live(value : int) received a non-positive value: %d" % value)
		return false
	
	if time_to_live < value:
		## Insufficient, this is actually a normal path too
		return false
	
	time_to_live -= value
	return true

func get_time_to_live_str() -> String:
	return TIME_TO_LIVE_TEXT % [
		time_to_live,
		DisplayUtility.plural_ending(time_to_live)
	]
