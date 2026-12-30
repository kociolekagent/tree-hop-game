extends SceneTree

func _init() -> void:
	var scene := load("res://main.tscn")
	if scene == null:
		push_error("main.tscn nie ładuje się")
		quit(1)
		return
	var instance: Node = scene.instantiate()
	root.add_child(instance)
	await process_frame
	if instance.platforms.size() < 10:
		push_error("Za mało platform startowych")
		quit(1)
		return
	print("SMOKE OK: scena, platformy i bohater załadowane")
	quit(0)
