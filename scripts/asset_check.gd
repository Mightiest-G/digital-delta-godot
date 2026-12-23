extends SceneTree
## Asset manifest check: godot --headless --path . -s scripts/asset_check.gd
## Verifies every roster/arena/weapon GLB the game expects exists.
## Assets are not in the GitHub repo — download assets/ per ASSETS.md
## (Cloudflare R2 manifest) into the project root, then re-import.
const Main := preload("res://scripts/main.gd")

func _init() -> void:
	var missing: Array = []
	var total := 0
	for r in Main.ROSTER:
		total += 1
		var path: String
		match r[0]:
			"Erica": path = "res://assets/erica.glb"
			"Gina": path = "res://assets/gina.glb"
			"Milky": path = "res://assets/milky.glb"
			_: path = "res://assets/port/fighters/%s.glb" % r[0]
		if not ResourceLoader.exists(path): missing.append(path)
	for a in Main.ARENAS:
		total += 1
		var path := "res://assets/port/arenas/%s.glb" % a[0]
		if not ResourceLoader.exists(path): missing.append(path)
	for w in Main.WEAPONS:
		total += 1
		var path := "res://assets/port/weapons/%s.glb" % w
		if not ResourceLoader.exists(path): missing.append(path)
	for path in missing:
		printerr("ASSET_CHECK MISSING ", path)
	if missing.is_empty():
		print("ASSET_CHECK PASS ", total, "/", total, " GLBs present")
		quit(0)
	else:
		printerr("ASSET_CHECK FAIL ", missing.size(), " missing of ", total,
			" — download assets/ per ASSETS.md (R2 manifest) into the project root, then re-import.")
		quit(1)
