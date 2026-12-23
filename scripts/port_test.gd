extends SceneTree
## Port asset load test: godot --headless --path candidate -s scripts/port_test.gd
const ASSETS := [
	"res://assets/port/fighters/Jeremy.glb", "res://assets/port/fighters/Nate.glb",
	"res://assets/port/fighters/Thema.glb", "res://assets/port/fighters/GinaPurple.glb",
	"res://assets/port/arenas/SuburbanStreet.glb",
	"res://assets/erica.glb", "res://assets/gina.glb", "res://assets/milky.glb"]

func _aabb(n: Node, acc: AABB, first: bool) -> Array:
	if n is MeshInstance3D:
		var a: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
		acc = a if first else acc.merge(a); first = false
	for c in n.get_children():
		var r := _aabb(c, acc, first); acc = r[0]; first = r[1]
	return [acc, first]

func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls): return n
	for c in n.get_children():
		var r := _find(c, cls)
		if r: return r
	return null

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var failures := 0
	for path in ASSETS:
		var ps: PackedScene = load(path)
		if ps == null:
			print("PORT_TEST FAIL load ", path); failures += 1; continue
		var inst: Node3D = ps.instantiate()
		root.add_child(inst)
		var r := _aabb(inst, AABB(), true)
		var a: AABB = r[0]
		var sk := _find(inst, "Skeleton3D") as Skeleton3D
		var ap := _find(inst, "AnimationPlayer") as AnimationPlayer
		print("PORT_TEST ", path.get_file(), " aabb_size=", a.size, " min_y=", a.position.y,
			" bones=", sk.get_bone_count() if sk else 0,
			" anims=", ap.get_animation_list().size() if ap else 0)
		if a.size.y <= 0.1: failures += 1
		inst.queue_free()
	print("PORT_TEST DONE failures=", failures)
	quit(1 if failures > 0 else 0)
