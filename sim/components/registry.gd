class_name ComponentRegistry
extends RefCounted
## type string -> ComponentSim script; unknown types get the base class.

# Godot 4.7 rejects bare class_name ids in a const dict; preload is constant.
const TYPES := {
	"client": preload("res://sim/components/client_sim.gd"),
	"lb": preload("res://sim/components/lb_sim.gd"),
	"app": preload("res://sim/components/app_sim.gd"),
	"db": preload("res://sim/components/db_sim.gd"),
	"replica": preload("res://sim/components/replica_sim.gd"),
	"cache": preload("res://sim/components/cache_sim.gd"),
	"cdn": preload("res://sim/components/cdn.gd"),
	"queue": preload("res://sim/components/queue.gd"),
	"worker": preload("res://sim/components/worker.gd"),
}


static func create(type_name: String, node: Dictionary, level: Dictionary) -> ComponentSim:
	var script: GDScript = TYPES.get(type_name, ComponentSim)
	return script.new(node, level)
