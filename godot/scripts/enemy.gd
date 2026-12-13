class_name Enemy
extends Node2D
## One monster. game.gd moves it with step() and handles hits and contact.

var kind := "zombie"
var hp := 1
var max_hp := 1
var speed := 70.0
var radius := 40.0
var knock := Vector2.ZERO
var sprite := Sprite2D.new()
var base_scale := Vector2.ONE
var half_h := 0.0
var t := 0.0
var flash := 0.0
var faces_left := true


func setup(k: String, wave: int, speed_mult: float) -> Enemy:
	kind = k
	var d: Dictionary = Rules.ENEMY[k]
	hp = Rules.enemy_hp(k, wave)
	max_hp = hp
	speed = d.speed * speed_mult * randf_range(0.9, 1.1)
	radius = d.radius
	var art: Array = UI.ZOMBIE
	var height := 115.0
	match k:
		"boss":
			height = 240.0
			sprite.self_modulate = Color(1.0, 0.75, 0.75)
		"bat":
			art = UI.BAT
			height = 60.0
			faces_left = false
		"ghost":
			art = UI.GHOST
			height = 92.0
			faces_left = false
	sprite.texture = UI.tex(art)
	var region: Rect2 = art[1]
	base_scale = Vector2.ONE * height / region.size.y
	sprite.scale = base_scale
	half_h = height / 2.0
	add_child(sprite)
	t = randf() * TAU
	return self


func step(delta: float, target: Vector2, ground_y: float) -> void:
	t += delta
	position += knock * delta
	knock = knock.move_toward(Vector2.ZERO, 1400.0 * delta)
	var dir_x := signf(target.x - position.x)
	match kind:
		"zombie", "boss":
			position.x += dir_x * speed * delta
			position.y = ground_y - half_h
			sprite.rotation = sin(t * 7.0) * 0.07
			sprite.position.y = -absf(sin(t * 7.0)) * 4.0
		"bat":
			var to := target + Vector2(0, -10) - position
			if to.length() > 1.0:
				position += to.normalized() * speed * delta
			position.y += sin(t * 6.0) * 40.0 * delta
			sprite.scale = Vector2(base_scale.x, base_scale.y * (0.7 + 0.3 * absf(sin(t * 16.0))))
		"ghost":
			position.x += dir_x * speed * delta
			var hover := target.y - 40.0 + sin(t * 2.2) * 70.0
			position.y = move_toward(position.y, hover, 90.0 * delta)
			sprite.self_modulate.a = 0.6 + 0.3 * sin(t * 3.0)
	if dir_x != 0.0:
		sprite.flip_h = (dir_x > 0.0) == faces_left
	if flash > 0.0:
		flash -= delta
		modulate = Color(2.2, 2.2, 2.2) if flash > 0.0 else Color.WHITE


## Returns true when this hit kills it.
func hit(dmg: int, from_dir: Vector2) -> bool:
	hp -= dmg
	flash = 0.08
	if from_dir != Vector2.ZERO:
		knock = from_dir.normalized() * (0.0 if kind == "boss" else 60.0)
	queue_redraw()
	return hp <= 0


func _draw() -> void:
	if max_hp <= 2 or hp >= max_hp:
		return
	var w := 70.0 if kind != "boss" else 160.0
	var y := -half_h - 16.0
	draw_rect(Rect2(-w / 2 - 2, y - 2, w + 4, 10), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(-w / 2, y, w * hp / max_hp, 6), Color("e8492f"))
