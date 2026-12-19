extends Node3D
class_name MapContract
## Root-script contract for a battlefield scene. The supplied map will either
## extend this class or be wrapped by a small adapter scene that does.
## The map never talks to the UI. GameSession and the server-facing layer do.

signal map_ready
signal map_failed(reason: String)

@export var map_id: String = ""
@export var display_name: String = ""
@export var supported_modes: PackedStringArray = PackedStringArray()

## Spawn markers for a team. The SERVER picks which marker a player uses; the
## client only uses this to place visuals once told.
func get_spawn_points(_team: int) -> Array[Node3D]:
	return []

## World bounds, for killzones, minimap framing and anti-cheat sanity checks.
func get_bounds() -> AABB:
	return AABB()

## Called after the scene is in the tree and before any player spawns.
## Override for async work; the base implementation reports ready at once.
func prepare() -> void:
	map_ready.emit()

## Free large, map-specific resources before the next map loads.
func release() -> void:
	pass

func get_info() -> Dictionary:
	return {"id": map_id, "name": display_name, "modes": supported_modes}
