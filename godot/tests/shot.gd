extends Node
## Screenshot helper (needs a real window, not --headless):
## godot --path . res://tests/shot.tscn -- scene=res://scenes/game.tscn wait=6 out=C:/x.png [--autoplay] [w=1280 h=720]

func _ready() -> void:
	var a := {}
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if a.has("w"):
		get_window().size = Vector2i(int(a.w), int(a.h))
	await get_tree().process_frame
	var s: Node = load(a.get("scene", "res://scenes/menu.tscn")).instantiate()
	get_parent().add_child.call_deferred(s)
	await get_tree().create_timer(float(a.get("wait", "2"))).timeout
	if a.has("click"):
		var xy: PackedStringArray = a.click.split(",")
		for pressed in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = pressed
			ev.position = Vector2(float(xy[0]), float(xy[1]))
			Input.parse_input_event(ev)
		await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a.get("out", "user://shot.png"))
	get_tree().quit()
