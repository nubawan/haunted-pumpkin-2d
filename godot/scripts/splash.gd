extends Control
## Logo fade, then the menu. Tap or key skips it.

var done := false


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/icon.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_preset(Control.PRESET_FULL_RECT)
	logo.offset_top = 90
	logo.offset_bottom = -90
	logo.modulate.a = 0.0
	add_child(logo)
	var tw := create_tween()
	tw.tween_property(logo, "modulate:a", 1.0, 0.5)
	tw.tween_interval(1.0)
	tw.tween_property(logo, "modulate:a", 0.0, 0.4)
	tw.tween_callback(_next)


func _input(ev: InputEvent) -> void:
	if (ev is InputEventMouseButton or ev is InputEventScreenTouch or ev is InputEventKey) and ev.is_pressed():
		_next()


func _next() -> void:
	if done:
		return
	done = true
	get_tree().change_scene_to_file.call_deferred("res://scenes/menu.tscn")
