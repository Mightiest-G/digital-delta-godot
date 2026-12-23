extends SceneTree
## Jeremy skin-canon closeup: front + 3/4, GinaPurple warm-brown reference.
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
	sun.rotation_degrees = Vector3(-45, -25, 0); sun.light_energy = 1.3
	root.add_child(sun)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.45, 0.55, 0.7)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.72, 0.8); e.ambient_light_energy = 0.9
	env.environment = e; root.add_child(env)
	var ground := MeshInstance3D.new(); var gm := BoxMesh.new()
	gm.size = Vector3(12, 0.1, 8)
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.35, 0.35, 0.38)
	gm.material = mat; ground.mesh = gm; ground.position = Vector3(0, -0.05, 0)
	root.add_child(ground)
	for spec in [["Jeremy", -1.15, 0.0], ["JeremyData", 0.0, 0.0], ["GinaPurple", 1.15, 0.0]]:
		var inst: Node3D = load("res://assets/port/fighters/%s.glb" % spec[0]).instantiate()
		inst.scale = Vector3.ONE * 1.8
		inst.position = Vector3(spec[1], 0, spec[2])
		root.add_child(inst)
		var ap := _find_anim(inst)
		if ap and ap.has_animation("Idle"):
			ap.play("Idle"); ap.seek(0.5, true)
		var label := Label3D.new(); label.text = spec[0]
		label.position = inst.position + Vector3(0, 3.45, 0.3)
		label.pixel_size = 0.0035; label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 72; label.modulate = Color(1, 1, 0.6)
		root.add_child(label)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.1, 4.6)
	root.add_child(cam)
	cam.look_at(Vector3(0, 1.55, 0))
	cam.current = true
	await process_frame
	await process_frame
	await create_timer(1.0).timeout
	var img := root.get_texture().get_image()
	img.save_png("res://screenshot-jeremy-skin.png")
	print("JEREMY_SHOT ", img.get_width(), "x", img.get_height())
	quit(0)
