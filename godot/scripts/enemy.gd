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
var mode := "hover"      # bat: hover -> windup -> dive -> rise -> hover
var mode_t := 1.5        # time left in the current bat mode
var dive_vel := Vector2.ZERO
var shot_t := 1.6        # ghost: time to next bolt
var wants_shot := false  # ghost: game.gd spawns the bolt and clears this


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
			_step_bat(delta, target, ground_y)
		"ghost":
			# Keeps its distance and lobs bolts, so standing still is never safe.
			var gap := absf(target.x - position.x)
			if gap > 340.0:
				position.x += dir_x * speed * delta
			elif gap < 240.0:
				position.x -= dir_x * speed * 0.6 * delta
			var hover := target.y - 140.0 + sin(t * 2.2) * 50.0
			position.y = move_toward(position.y, hover, 90.0 * delta)
			sprite.self_modulate.a = 0.6 + 0.3 * sin(t * 3.0)
			shot_t -= delta
			if shot_t <= 0.0:
				shot_t = 2.8
				wants_shot = true
	if dir_x != 0.0:
		sprite.flip_h = (dir_x > 0.0) == faces_left
	if flash > 0.0:
		flash -= delta
		modulate = Color(2.2, 2.2, 2.2) if flash > 0.0 else Color.WHITE


func _step_bat(delta: float, target: Vector2, ground_y: float) -> void:
	mode_t -= delta
	match mode:
		"hover", "rise":
			# Circles above the pumpkin, slightly off to one side.
			var spot := Vector2(target.x + sin(t * 1.3) * 140.0, ground_y - 300.0 + sin(t * 6.0) * 12.0)
			var to := spot - position
			if to.length() > 1.0:
				position += to.normalized() * minf(speed * 1.4 * delta, to.length())
			if mode_t <= 0.0 and to.length() < 120.0:
				mode = "windup"
				mode_t = 0.55
		"windup":
			# Shivers in place: the warning before the dive.
			sprite.position = Vector2(randf_range(-4, 4), randf_range(-4, 4))
			if mode_t <= 0.0:
				sprite.position = Vector2.ZERO
				mode = "dive"
				dive_vel = (target - position).normalized() * maxf(speed * 3.2, 380.0)
		"dive":
			# Locked on where the pumpkin was: moving away dodges it.
			position += dive_vel * delta
			if position.y > ground_y - 25.0 or mode_t < -1.5:
				mode = "rise"
				mode_t = randf_range(1.2, 2.0)
	sprite.self_modulate = Color(1.6, 0.6, 0.6) if mode == "windup" else Color.WHITE
	var flap := 26.0 if mode == "dive" else 16.0
	sprite.scale = Vector2(base_scale.x, base_scale.y * (0.7 + 0.3 * absf(sin(t * flap))))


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
