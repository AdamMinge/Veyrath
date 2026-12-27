class_name Simulation
extends Node
## Owns one GECS [World] and advances it at a fixed rate.
##
## The simulation knows nothing about networking, persistence or presentation.

## Number of completed ticks since [method start].
var tick := 0
var world: World

var _timestep: FixedTimestep
var _last_update_usec := 0
var _log: AppLog


func _init(tick_rate: int, app_log: AppLog) -> void:
	_timestep = FixedTimestep.new(tick_rate)
	_log = app_log
	set_process(false)


## Creates the world and begins ticking. The node must be inside the tree.
func start(systems: Array[System] = []) -> Error:
	if world != null:
		return ERR_ALREADY_IN_USE
	for system in systems:
		if system.group not in SystemGroups.ORDER:
			# GECS silently never runs a system whose group is not processed.
			_log.error("system has an unknown group", {"group": system.group})
			return ERR_INVALID_PARAMETER

	world = World.new()
	world.name = "World"
	add_child(world)
	_activate_world()
	world.add_systems(systems, true)

	tick = 0
	_last_update_usec = Time.get_ticks_usec()
	set_process(true)
	_log.info(
		"simulation started", {"tick_rate_hz": _timestep.tick_rate, "systems": systems.size()}
	)
	return OK


## Destroys the world with everything in it. Does nothing when not running.
func stop() -> void:
	if world == null:
		return
	set_process(false)
	_activate_world()
	world.purge(false)
	world.free()
	world = null
	_log.info("simulation stopped", {"ticks": tick, "dropped_ticks": _timestep.dropped_steps})


## Runs exactly one tick, regardless of elapsed time.
func step() -> void:
	_activate_world()
	for group in SystemGroups.ORDER:
		world.process(_timestep.step_seconds, group)
	tick += 1


func _process(_delta: float) -> void:
	# The monotonic clock is used instead of delta because the engine smooths
	# delta and scales it by Engine.time_scale.
	var now := Time.get_ticks_usec()
	var dropped_before := _timestep.dropped_steps
	for i in _timestep.advance(now - _last_update_usec):
		step()
	_last_update_usec = now
	if _timestep.dropped_steps > dropped_before:
		_log.warning(
			"simulation is falling behind",
			{"tick": tick, "dropped_ticks": _timestep.dropped_steps - dropped_before}
		)


# Parts of GECS (Entity.add_components, Entity.enabled, System.setup) act on the
# global ECS.world rather than on the owning world. Selecting this world before
# touching it is what keeps several worlds in one process isolated (ADR 0008).
func _activate_world() -> void:
	if ECS.world != world:
		ECS.world = world
