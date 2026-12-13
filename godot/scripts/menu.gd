extends Control
## Main menu with Play, Upgrades shop, How to play, Credits.

const HELP := "Move:  A / D     Jump:  Space / W\nAim and shoot:  hold the mouse or a finger where you want seeds to fly\nTouch:  arrows bottom-left, jump bottom-right\n\nJump over zombies, or land on them to STOMP.\nBats shiver, then dive: step aside.  Shoot or dodge ghost orbs.\nGrab dropped coins before they fade, and spend them on upgrades."
const CREDITS := "HAUNTED PUMPKIN\n\nDeveloper: Zayan Shahid\ngithub.com/nubawan\n\nSprites: generated with ChatGPT, designed using Ideogram AI\n\nSound effect: freesound_community on Pixabay\n\"Monster Attack\" by SJLeilani (freesound.org)\n\nMade with Godot Engine"

var coin_label: Label
var best_label: Label
var overlay: Control


func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/splash.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# The title is painted into splash.png, so buttons go low, over the pumpkin's base.
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.offset_bottom = -36
	add_child(col)
	var play := UI.button("PLAY", _play, Vector2(360, 78), 40)
	col.add_child(play)
	col.add_child(UI.button("UPGRADES", _show_shop, Vector2(360, 62), 28))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(UI.button("HOW TO PLAY", _show_help, Vector2(174, 56), 20))
	row.add_child(UI.button("CREDITS", _show_credits, Vector2(174, 56), 20))
	col.add_child(row)
	if not OS.has_feature("web"):
		col.add_child(UI.button("QUIT", func(): get_tree().quit(), Vector2(360, 52), 22))

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top.offset_top = 18
	top.offset_right = -18
	top.add_theme_constant_override("separation", 10)
	add_child(top)
	top.add_child(UI.coin_icon(30))
	coin_label = UI.label("", 32, UI.GOLD)
	top.add_child(coin_label)
	var mute := UI.button("", func(): pass, Vector2(130, 48), 20)
	mute.text = "SOUND OFF" if Save.muted else "SOUND ON"
	mute.pressed.connect(func():
		Music.toggle_mute()
		mute.text = "SOUND OFF" if Save.muted else "SOUND ON")
	top.add_child(mute)

	best_label = UI.label("", 24)
	best_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	best_label.offset_left = 20
	best_label.offset_top = -50
	best_label.offset_bottom = -16
	best_label.offset_right = 420
	add_child(best_label)
	var ver := UI.label("v0.3", 20, Color(1, 1, 1, 0.6))
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.offset_left = -80
	ver.offset_top = -44
	ver.offset_right = -16
	ver.offset_bottom = -12
	add_child(ver)
	refresh()

	# Gentle pulse draws the eye to the main action.
	play.pivot_offset = Vector2(180, 39)
	var tw := play.create_tween().set_loops()
	tw.tween_property(play, "scale", Vector2(1.04, 1.04), 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(play, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)


func refresh() -> void:
	coin_label.text = str(Save.coins)
	best_label.text = "Best: %d   Wave %d" % [Save.best_score, Save.best_wave] if Save.best_wave > 0 else ""


func _play() -> void:
	if not Save.seen_help:
		Save.seen_help = true
		Save.save_data()
		_show_help(true)
		return
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _close() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null
	refresh()


func _open(title: String, body: Control, then_play := false) -> void:
	_close()
	overlay = UI.overlay(0.65)
	var p := UI.panel(Vector2(640, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	v.add_child(UI.label(title, 48, UI.ORANGE))
	v.add_child(body)
	if then_play:
		v.add_child(UI.button("START", func(): get_tree().change_scene_to_file("res://scenes/game.tscn")))
	else:
		v.add_child(UI.button("BACK", _close))
	overlay.get_node("Center").add_child(p)
	add_child(overlay)


func _show_help(then_play := false) -> void:
	var l := UI.label(HELP, 24)
	_open("HOW TO PLAY", l, then_play)


func _show_credits() -> void:
	var l := UI.label(CREDITS, 22)
	_open("CREDITS", l)


func _show_shop() -> void:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	var coins := HBoxContainer.new()
	coins.alignment = BoxContainer.ALIGNMENT_CENTER
	coins.add_child(UI.coin_icon(28))
	coins.add_child(UI.label("  %d" % Save.coins, 30, UI.GOLD))
	list.add_child(coins)
	for id in Rules.SHOP:
		var item: Dictionary = Rules.SHOP[id]
		var level: int = Save.shop.get(id, 0)
		var cost := Rules.shop_cost(id, level)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name := UI.label("%s   Lv %d/%d" % [item.name, level, item.costs.size()], 26, UI.ORANGE)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.add_child(name)
		var d := UI.label(item.desc, 20)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.add_child(d)
		row.add_child(info)
		var b := UI.button("MAX" if cost < 0 else "%d" % cost, func():
			if Save.buy(id):
				_show_shop(), Vector2(130, 56), 26)
		b.disabled = cost < 0 or Save.coins < cost
		row.add_child(b)
		list.add_child(row)
	_open("UPGRADES", list)
