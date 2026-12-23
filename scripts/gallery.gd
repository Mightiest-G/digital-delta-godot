extends SceneTree
## Roster gallery screenshot for skin-canon / model check:
## xvfb-run godot --path candidate -s scripts/gallery.gd
const IDS := ["Erica","EricaCombat","Jeremy","Gina","GinaPurple","Thema","Nate","Milky",
 "Ramon","Lyon","Pink","Damon","Mobius","Nefarious","Simon","Gordan","Eric","Monica",
 "Natrena","Oscur","Chronos","MaliceKing","JeremyData","ThemaBase","NateBase"]

func _path(id: String) -> String:
	match id:
		"Erica": return "res://assets/erica.glb"
		"Gina": return "res://assets/gina.glb"
		"Milky": return "res://assets/milky.glb"
		_: return "res://assets/port/fighters/%s.glb" % id

func _scale(id: String) -> float:
	match id:
		"Erica": return 1.55
		"Gina": return 1.82
		"Milky": return 2.10
		_: return 1.8

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer: return n
	for c in n.get_children():
		var f := _find_anim(c)
		if f: return f
	return null

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -20, 0); sun.light_energy = 1.3
	root.add_child(sun)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.45, 0.55, 0.7)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.72, 0.8); e.ambient_light_energy = 0.9
	env.environment = e; root.add_child(env)
	var ground := MeshInstance3D.new(); var gm := BoxMesh.new()
	gm.size = Vector3(30, 0.1, 14)
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.35, 0.35, 0.38)
	gm.material = mat; ground.mesh = gm; ground.position = Vector3(0, -0.05, -2)
	root.add_child(ground)
	for i in IDS.size():
		var id: String = IDS[i]
		var inst: Node3D = load(_path(id)).instantiate()
		inst.scale = Vector3.ONE * _scale(id) * 0.85
		inst.position = Vector3(-7.2 + (i % 5) * 3.6, 0, -6.4 + (i / 5) * 3.0)
		inst.rotation.y = 0.0
		root.add_child(inst)
		var ap := _find_anim(inst)
		if ap:
			var idle := "Block" if id == "Erica" else "Idle"
			if ap.has_animation(idle):
				ap.play(idle)
				ap.seek(0.5, true)
		var label := Label3D.new(); label.text = id
		label.position = inst.position + Vector3(0, 2.9, 0.4)
		label.pixel_size = 0.004
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 72; label.modulate = Color(1, 1, 0.6)
		root.add_child(label)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 5.2, 11.5)
	root.add_child(cam)
	cam.look_at(Vector3(0, 1.2, -2))
	cam.current = true
	await process_frame
	await process_frame
	await create_timer(1.2).timeout
	var img := root.get_texture().get_image()
	img.save_png("res://screenshot-roster.png")
	print("GALLERY screenshot ", img.get_width(), "x", img.get_height())
	quit(0)
