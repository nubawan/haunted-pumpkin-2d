class_name UI
extends RefCounted
## Shared look: sprite regions from the original art, and styled buttons, labels, panels.

const ORANGE := Color("f28c28")
const CREAM := Color("ffe2b8")
const GOLD := Color("ffd24a")
const SHEET := "res://assets/spritesheet.png"

# Regions measured from the alpha channel of the original Unity sprites.
const PUMPKIN := ["res://assets/pumpkin.png", Rect2(77, 14, 226, 230)]
const ZOMBIE := ["res://assets/zombie.png", Rect2(12, 18, 265, 335)]
const GHOST := ["res://assets/ghost.png", Rect2(9, 16, 271, 238)]
const BAT := [SHEET, Rect2(1049, 646, 187, 107)]
const SEED := [SHEET, Rect2(216, 611, 107, 100)]
const FLAME := [SHEET, Rect2(606, 661, 91, 99)]
const BLUE_FLAME := [SHEET, Rect2(760, 653, 90, 107)]
const ORB := [SHEET, Rect2(895, 650, 95, 110)]
const FIREBALL := [SHEET, Rect2(403, 600, 142, 140)]
const HEART := [SHEET, Rect2(181, 815, 75, 85)]
const PAUSE := [SHEET, Rect2(597, 797, 127, 112)]

static var _cache := {}


static func tex(art: Array) -> AtlasTexture:
	var key := "%s%s" % art
	if not _cache.has(key):
		var t := AtlasTexture.new()
		t.atlas = load(art[0])
		t.region = art[1]
		_cache[key] = t
	return _cache[key]


static func box(bg: Color, border := ORANGE, radius := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(4)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(16)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 6
	return s


static func label(text: String, size := 32, color := CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.02))
	l.add_theme_constant_override("outline_size", maxi(4, size / 4))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, on_press: Callable, min_size := Vector2(340, 70), font := 32) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_stylebox_override("normal", box(Color(0.2, 0.12, 0.08, 0.92)))
	b.add_theme_stylebox_override("hover", box(Color(0.34, 0.19, 0.1, 0.95), Color("ffb347")))
	b.add_theme_stylebox_override("pressed", box(Color(0.13, 0.08, 0.05, 0.95), Color("ffb347")))
	b.add_theme_stylebox_override("disabled", box(Color(0.12, 0.1, 0.09, 0.8), Color(0.4, 0.33, 0.27)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.5, 0.45))
	b.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.02))
	b.add_theme_constant_override("outline_size", 6)
	b.pressed.connect(on_press)
	# Small squash on press: feedback on touch screens, where there is no hover.
	b.button_down.connect(func(): b.pivot_offset = b.size / 2; b.scale = Vector2(0.95, 0.95))
	b.button_up.connect(func(): b.scale = Vector2.ONE)
	return b


static func panel(min_size := Vector2(560, 0)) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = min_size
	p.add_theme_stylebox_override("panel", box(Color(0.1, 0.06, 0.05, 0.94), ORANGE, 18))
	return p


## Full-screen dim layer that centers its content; blocks clicks to what is behind.
static func overlay(dim := 0.6) -> Control:
	var root := ColorRect.new()
	root.color = Color(0.02, 0.01, 0.03, dim)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new()
	c.name = "Center"
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	return root


static func coin_icon(size := 26.0) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(size, size)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = GOLD
	s.border_color = Color("b8781c")
	s.set_border_width_all(3)
	s.set_corner_radius_all(int(size))
	p.add_theme_stylebox_override("panel", s)
	return p


## Sprite fitted to a height in pixels, keeping its aspect.
static func icon(art: Array, height: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(art)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var region: Rect2 = art[1]
	r.custom_minimum_size = Vector2(height * region.size.x / region.size.y, height)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
