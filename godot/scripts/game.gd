extends Node2D
## The run: waves, aimed shooting, jumping, monsters, coin pickups, HUD, upgrade cards, pause and game over.
## Everything moves in step(delta) so tests can drive it with fixed time steps.

const PLAYER_R := 34.0
const PLAYER_H := 92.0
const SEED_SPEED := 680.0
const ARROW_ZONE := 230.0
const IFRAMES := 1.0
const GRAVITY := 2600.0
const JUMP_V := 1050.0
const STOMP_V := 760.0
const BOLT_SPEED := 240.0
const COIN_LIFE := 5.0
const PICKUP_R := 64.0

var rng := RandomNumberGenerator.new()
var view := Vector2(1280, 720)
var ground_y := 610.0
var stats := {}
var wave := 0
var plan := {}
var score := 0
var coins_run := 0.0     # earned but not yet banked into Save.coins
var coins_total := 0     # banked during this run, for the game-over screen
var state := "play"      # play | pick | paused | over
var to_spawn: Array = []
var spawn_timer := 0.0
var fire_timer := 0.0
var player_vy := 0.0
var aim_touches := {}    # touch index -> screen position while a finger aims
var mouse_aim := false   # left mouse held
var invuln := 0.0
var touch_dirs := {}     # touch index -> -1 or 1 while a finger holds an arrow
var enemies: Array = []
var seeds: Array = []
var bolts: Array = []    # ghost shots
var pickups: Array = []  # coins on the ground
var hits := {}           # what hurt the pumpkin this run, for balancing
var offers: Array = []
var shake := 0.0
var t := 0.0
var autoplay := false
var pick_delay := 0.0

var stage := Node2D.new()
var bg := Sprite2D.new()
var world := Node2D.new()
var player := Node2D.new()
var psprite := Sprite2D.new()
var pscale := Vector2.ONE

var hud := CanvasLayer.new()
var hearts := HBoxContainer.new()
var wave_label: Label
var score_label: Label
var coin_label: Label
var banner: Label
var flash := ColorRect.new()
var arrows: Arrows
var overlay: Control


func _ready() -> void:
	rng.randomize()
	autoplay = "--autoplay" in OS.get_cmdline_user_args()
	_build_world()
	_build_hud()
	layout()
	get_viewport().size_changed.connect(layout)
	stats = Rules.base_stats(Save.shop)
	player.position = Vector2(view.x / 2, ground_y - PLAYER_H / 2)
	refresh_hud()
	start_wave()


func _process(delta: float) -> void:
	step(minf(delta, 0.05))


# --- building --------------------------------------------------------------

func _build_world() -> void:
	add_child(stage)
	bg.texture = load("res://assets/bg.png")
	bg.centered = false
	stage.add_child(bg)
	stage.add_child(world)
	psprite.texture = UI.tex(UI.PUMPKIN)
	pscale = Vector2.ONE * PLAYER_H / UI.PUMPKIN[1].size.y
	psprite.scale = pscale
	player.add_child(psprite)
	world.add_child(player)


func _build_hud() -> void:
	add_child(hud)
	flash.color = Color(0.85, 0.05, 0.05, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flash)

	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	for side in ["left", "right", "top"]:
		top.add_theme_constant_override("margin_" + side, 18)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(top)
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(bar)

	hearts.add_theme_constant_override("separation", 4)
	hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(hearts)

	wave_label = UI.label("WAVE 1", 40, UI.ORANGE)
	wave_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(wave_label)

	var right := HBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_END
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 14)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(right)
	score_label = UI.label("0", 34)
	right.add_child(score_label)
	right.add_child(UI.coin_icon())
	coin_label = UI.label("0", 34, UI.GOLD)
	right.add_child(coin_label)
	var pause_btn := TextureButton.new()
	pause_btn.texture_normal = UI.tex(UI.PAUSE)
	pause_btn.ignore_texture_size = true
	pause_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	pause_btn.custom_minimum_size = Vector2(58, 52)
	pause_btn.pressed.connect(func(): if state == "play": set_paused())
	right.add_child(pause_btn)

	banner = UI.label("", 84, UI.ORANGE)
	banner.set_anchors_preset(Control.PRESET_CENTER)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	banner.modulate.a = 0.0
	hud.add_child(banner)

	arrows = Arrows.new()
	arrows.set_anchors_preset(Control.PRESET_FULL_RECT)
	arrows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrows.visible = DisplayServer.is_touchscreen_available()
	hud.add_child(arrows)


func layout() -> void:
	view = get_viewport_rect().size
	var s := maxf(view.x / 1000.0, view.y / 590.0)
	bg.scale = Vector2(s, s)
	bg.position = Vector2((view.x - 1000.0 * s) / 2.0, view.y - 590.0 * s)
	ground_y = view.y - 82.0 * s  # the grass line in bg.png sits 82px above its bottom
	player.position.y = ground_y - PLAYER_H / 2.0
	player.position.x = clampf(player.position.x, 50.0, view.x - 50.0)


# --- the loop --------------------------------------------------------------

func step(delta: float) -> void:
	t += delta
	_step_effects(delta)
	if state == "pick" and autoplay:
		pick_delay -= delta
		if pick_delay <= 0.0:
			pick(0)
	if state != "play":
		return

	spawn_timer -= delta
	if not to_spawn.is_empty() and spawn_timer <= 0.0:
		_spawn_next()
		spawn_timer = plan.spawn_gap

	var dir := _autoplay_dir() if autoplay else move_input()
	player.position.x = clampf(player.position.x + dir * stats.speed * delta, 50.0, view.x - 50.0)
	_step_jump(delta)
	_animate_player(dir, delta)

	fire_timer -= delta
	var aim = _autoplay_aim() if autoplay else aim_point()
	if fire_timer <= 0.0 and aim != null:
		_fire_toward(aim)
		fire_timer = stats.fire_interval

	for s in seeds.duplicate():
		if not s.step(delta) or not Rect2(Vector2(-100, -100), view + Vector2(200, 200)).has_point(s.position):
			_remove_seed(s)
			continue
		for b in bolts.duplicate():
			if s.position.distance_to(b.position) < 26.0:
				_burst(b.position, Color("8fe36b"), 8)
				_remove_node(bolts, b)
		for e in enemies.duplicate():
			if s.hit_ids.has(e.get_instance_id()) or s.position.distance_to(e.position) > e.radius + 10.0:
				continue
			s.hit_ids[e.get_instance_id()] = true
			damage_enemy(e, s.damage, s.vel)
			if s.pierce <= 0:
				_remove_seed(s)
				break
			s.pierce -= 1

	invuln -= delta
	for e in enemies.duplicate():
		e.step(delta, player.position, ground_y)
		if e.wants_shot:
			e.wants_shot = false
			_spawn_bolt(e.position, player.position)
		if e.position.distance_to(player.position) < e.radius + PLAYER_R:
			if _is_stomp(e):
				player_vy = -STOMP_V
				_popup(e.position + Vector2(0, -e.half_h), "STOMP!")
				damage_enemy(e, stats.damage * 2, Vector2.ZERO)
				continue
			if invuln <= 0.0:
				hurt_player(e.kind)
				if state == "over":
					return
			if e.kind == "bat":
				_burst(e.position, Color("3b3352"), 14)
				remove_enemy(e)
			else:
				e.knock = Vector2(signf(e.position.x - player.position.x) * 380.0, 0.0)

	for b in bolts.duplicate():
		b.position += b.vel * delta
		b.rotation += 6.0 * delta
		b.life -= delta
		if b.life <= 0.0:
			_remove_node(bolts, b)
		elif b.position.distance_to(player.position) < 16.0 + PLAYER_R and invuln <= 0.0:
			_burst(b.position, Color("8fe36b"), 10)
			_remove_node(bolts, b)
			hurt_player("bolt")
			if state == "over":
				return

	for c in pickups.duplicate():
		c.step(delta, ground_y)
		if c.position.distance_to(player.position) < PICKUP_R:
			_collect(c)
		elif c.life <= 0.0:
			_remove_node(pickups, c)

	if to_spawn.is_empty() and enemies.is_empty():
		wave_cleared()


## Where the player is aiming in world space, or null when nobody aims (then nothing fires).
func aim_point() -> Variant:
	var p = null
	if mouse_aim:
		p = get_viewport().get_mouse_position()
	for v in aim_touches.values():
		p = v
	return null if p == null else p - stage.position


func jump() -> void:
	if state == "play" and _on_ground():
		player_vy = -JUMP_V
		psprite.scale = pscale * Vector2(0.8, 1.25)


func _on_ground() -> bool:
	return player.position.y >= ground_y - PLAYER_H / 2.0 - 0.5


func _step_jump(delta: float) -> void:
	var floor_y := ground_y - PLAYER_H / 2.0
	if player_vy == 0.0 and _on_ground():
		return
	player_vy += GRAVITY * delta
	player.position.y += player_vy * delta
	if player.position.y >= floor_y:
		player.position.y = floor_y
		player_vy = 0.0
		psprite.scale = pscale * Vector2(1.2, 0.82)


## Falling onto a walker from above squashes it instead of hurting the pumpkin.
func _is_stomp(e: Enemy) -> bool:
	return (e.kind == "zombie" or e.kind == "boss") and player_vy > 0.0 \
		and player.position.y < e.position.y - e.half_h * 0.4


func move_input() -> float:
	var d := 0.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		d -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		d += 1.0
	for v in touch_dirs.values():
		d += v
	return clampf(d, -1.0, 1.0)


## Demo/balance bot: dodges dives and bolts, jumps walkers, grabs safe coins, aims at the nearest monster.
func _autoplay_dir() -> float:
	var px := player.position.x
	for e in enemies:
		if e.kind == "bat" and (e.mode == "windup" or e.mode == "dive") and absf(e.position.x - px) < 260.0:
			return _away_from(e.position.x)
		if (e.kind == "zombie" or e.kind == "boss") and absf(e.position.x - px) < e.radius + 90.0:
			jump()
	for b in bolts:
		if b.position.distance_to(player.position) < 200.0:
			return _away_from(b.position.x + b.vel.x * 0.3)
	var e := nearest_enemy()
	if e and absf(e.position.x - px) < 200.0 and e.kind != "bat":
		return _away_from(e.position.x)
	for c in pickups:
		if absf(c.position.x - px) > 20.0:
			return signf(c.position.x - px)
	if e == null:
		return signf(view.x / 2.0 - px) if absf(view.x / 2.0 - px) > 40.0 else 0.0
	return 0.0


func _away_from(x: float) -> float:
	var away := -signf(x - player.position.x)
	if (away < 0.0 and player.position.x < 120.0) or (away > 0.0 and player.position.x > view.x - 120.0):
		away = -away  # cornered: jump over it
		jump()
	return away


func _autoplay_aim() -> Variant:
	var e := nearest_enemy()
	return null if e == null else e.position


func _animate_player(dir: float, delta: float) -> void:
	if dir != 0.0:
		psprite.flip_h = dir < 0.0
		psprite.rotation = lerpf(psprite.rotation, dir * 0.18, 10.0 * delta)
		psprite.position.y = -absf(sin(t * 14.0)) * 9.0
	else:
		psprite.rotation = lerpf(psprite.rotation, 0.0, 10.0 * delta)
		psprite.position.y = sin(t * 3.0) * 2.0
	psprite.scale = psprite.scale.lerp(pscale, 12.0 * delta)
	psprite.visible = invuln <= 0.0 or fmod(t, 0.16) < 0.1


func _step_effects(delta: float) -> void:
	if shake > 0.0:
		shake = maxf(0.0, shake - delta)
		stage.position = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 14.0 * shake / 0.35
	else:
		stage.position = Vector2.ZERO
	flash.color.a = maxf(0.0, flash.color.a - delta * 1.6)


# --- waves -----------------------------------------------------------------

func start_wave() -> void:
	wave += 1
	plan = Rules.wave_plan(wave)
	to_spawn.clear()
	for kind in ["zombie", "bat", "ghost"]:
		for i in plan[kind]:
			to_spawn.append(kind)
	to_spawn.shuffle()
	if plan.boss:
		to_spawn.append("boss")
	spawn_timer = 0.6
	state = "play"
	wave_label.text = "WAVE %d" % wave
	show_banner("BOSS WAVE!" if plan.boss else "WAVE %d" % wave)


func _spawn_next() -> void:
	var kind: String = to_spawn.pop_front()
	var side := -60.0 if rng.randf() < 0.5 else view.x + 60.0
	var y := ground_y - 60.0
	match kind:
		"bat": y = rng.randf_range(90.0, ground_y - 220.0)
		"ghost": y = ground_y - 170.0
		"boss": side = -140.0 if side < 0.0 else view.x + 140.0
	spawn_enemy(kind, Vector2(side, y))


func spawn_enemy(kind: String, pos: Vector2) -> Enemy:
	var e := Enemy.new().setup(kind, maxi(wave, 1), plan.get("speed_mult", 1.0))
	e.position = pos
	world.add_child(e)
	enemies.append(e)
	return e


func remove_enemy(e: Enemy) -> void:
	enemies.erase(e)
	e.queue_free()


func wave_cleared() -> void:
	for c in pickups.duplicate():
		_collect(c)  # the wave is won: sweep up coins still on the ground
	_bank_coins()
	state = "pick"
	pick_delay = 0.9
	offers = Rules.offer(stats, rng)
	_show_pick()


func pick(i: int) -> void:
	if state != "pick" or i >= offers.size():
		return
	Rules.apply_upgrade(stats, offers[i])
	refresh_hud()
	close_overlay()
	start_wave()


func _bank_coins() -> void:
	var whole := int(coins_run)
	if whole <= 0:
		return
	coins_run -= whole
	coins_total += whole
	Save.coins += whole
	Save.save_data()


# --- combat ----------------------------------------------------------------

func nearest_enemy() -> Enemy:
	var best: Enemy = null
	var best_d := INF
	for e in enemies:
		var on_screen: bool = e.position.x > -20.0 and e.position.x < view.x + 20.0
		var d: float = e.position.distance_squared_to(player.position)
		if on_screen and d < best_d:
			best = e
			best_d = d
	return best


func _fire_toward(target: Vector2) -> void:
	var origin := player.position + Vector2(0, -12)
	if target.distance_to(origin) < 1.0:
		return
	var base := (target - origin).normalized()
	var n: int = stats.shots
	for i in n:
		fire_seed(origin, base.rotated((i - (n - 1) / 2.0) * 0.14))
	psprite.flip_h = base.x < 0.0
	psprite.scale = pscale * Vector2(1.15, 0.88)
	Music.shoot()


func fire_seed(origin: Vector2, dir: Vector2) -> Seed:
	var s := Seed.new().setup(origin, dir, SEED_SPEED, stats.damage, stats.pierce)
	world.add_child(s)
	seeds.append(s)
	return s


func _remove_seed(s: Seed) -> void:
	_remove_node(seeds, s)


func _remove_node(list: Array, n: Node) -> void:
	list.erase(n)
	n.queue_free()


func _spawn_bolt(from: Vector2, at: Vector2) -> void:
	var b := Bolt.new()
	b.position = from
	b.vel = (at - from).normalized() * BOLT_SPEED
	world.add_child(b)
	bolts.append(b)


func _drop_coins(pos: Vector2, value: float) -> void:
	var n := clampi(int(value), 1, 5)
	for i in n:
		var c := Coin.new()
		c.position = pos
		c.value = value / n
		c.vel = Vector2(rng.randf_range(-140, 140), rng.randf_range(-420, -260))
		world.add_child(c)
		pickups.append(c)


func _collect(c: Coin) -> void:
	coins_run += c.value
	_remove_node(pickups, c)
	refresh_hud()


func damage_enemy(e: Enemy, dmg: int, dir: Vector2) -> void:
	if e.hit(dmg, dir):
		kill_enemy(e, true)
	else:
		_burst(e.position, Color("ffb347"), 5)


func kill_enemy(e: Enemy, by_player: bool) -> void:
	if not enemies.has(e):
		return  # already dead this frame (tap and seed together)
	if by_player:
		var d: Dictionary = Rules.ENEMY[e.kind]
		score += d.score
		_drop_coins(e.position, d.coins * stats.coin_mult)
		_popup(e.position + Vector2(0, -e.half_h), "+%d" % d.score)
		refresh_hud()
	var colors := {"zombie": Color("6aa84f"), "boss": Color("b04848"), "bat": Color("3b3352"), "ghost": Color("c9c9d8")}
	_burst(e.position, colors[e.kind], 30 if e.kind == "boss" else 16)
	if e.kind == "boss":
		shake = 0.35
	remove_enemy(e)


func hurt_player(by := "") -> void:
	hits[by] = hits.get(by, 0) + 1
	stats.hp -= 1
	invuln = IFRAMES
	shake = 0.35
	flash.color.a = 0.45
	refresh_hud()
	if stats.hp <= 0:
		game_over()


func game_over() -> void:
	state = "over"
	_release_input()
	_bank_coins()
	var best := Save.record_run(score, wave)
	var tw := create_tween()
	tw.tween_property(psprite, "rotation", PI / 2.0, 0.5)
	tw.parallel().tween_property(psprite, "modulate", Color(0.4, 0.4, 0.4), 0.5)
	_show_over(best)


# --- input -----------------------------------------------------------------

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			arrows.visible = true
			var z := touch_zone(ev.position)
			if z == 2.0:
				jump()
			elif z != 0.0:
				touch_dirs[ev.index] = z
			else:
				aim_touches[ev.index] = ev.position
		else:
			touch_dirs.erase(ev.index)
			aim_touches.erase(ev.index)
	elif ev is InputEventScreenDrag:
		if touch_dirs.has(ev.index):
			var z := touch_zone(ev.position)
			if z == -1.0 or z == 1.0:
				touch_dirs[ev.index] = z
		elif aim_touches.has(ev.index):
			aim_touches[ev.index] = ev.position
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.device != InputEvent.DEVICE_ID_EMULATION:  # touches already handled above
			mouse_aim = ev.pressed
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_SPACE, KEY_W, KEY_UP:
				jump()
			KEY_ESCAPE, KEY_P:
				if state == "play":
					set_paused()
				elif state == "paused":
					resume()
			KEY_1, KEY_2, KEY_3:
				pick(ev.keycode - KEY_1)


## Bottom-left: left and right buttons (-1, 1). Bottom-right: jump (2). Anywhere else aims (0).
func touch_zone(p: Vector2) -> float:
	if p.y < view.y - ARROW_ZONE:
		return 0.0
	if p.x < 175.0:
		return -1.0
	if p.x < 340.0:
		return 1.0
	if p.x > view.x - 220.0:
		return 2.0
	return 0.0


func _release_input() -> void:
	touch_dirs.clear()
	aim_touches.clear()
	mouse_aim = false


func _notification(what: int) -> void:
	# A tab switch, call or notification shade never sends the touch release: drop held touches.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_release_input()
		if state == "play" and not autoplay:  # the bot keeps playing for recordings
			set_paused()


# --- HUD and overlays ------------------------------------------------------

func refresh_hud() -> void:
	if hearts.get_child_count() != stats.max_hp:
		for c in hearts.get_children():
			c.queue_free()
		for i in stats.max_hp:
			hearts.add_child(UI.icon(UI.HEART, 40.0))
	for i in hearts.get_child_count():
		hearts.get_child(i).modulate = Color.WHITE if i < stats.hp else Color(0.2, 0.2, 0.25, 0.7)
	score_label.text = str(score)
	coin_label.text = str(Save.coins + int(coins_run))


func show_banner(text: String) -> void:
	banner.text = text
	banner.pivot_offset = banner.size / 2.0
	var tw := create_tween()
	banner.modulate.a = 0.0
	banner.scale = Vector2(1.6, 1.6)
	tw.tween_property(banner, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.9)
	tw.tween_property(banner, "modulate:a", 0.0, 0.4)


func _popup(pos: Vector2, text: String) -> void:
	var l := UI.label(text, 26, UI.GOLD)
	l.position = pos - Vector2(40, 20)
	l.size = Vector2(80, 40)
	world.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 50.0, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tw.tween_callback(l.queue_free)


func _burst(pos: Vector2, color: Color, amount: int) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.55
	p.spread = 180.0
	p.direction = Vector2.UP
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 300.0
	p.gravity = Vector2(0, 600)
	p.scale_amount_min = 5.0
	p.scale_amount_max = 9.0
	p.color = color
	world.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func close_overlay() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null


func _open_overlay(content: Control, dim := 0.6) -> void:
	close_overlay()
	overlay = UI.overlay(dim)
	overlay.get_node("Center").add_child(content)
	hud.add_child(overlay)
	content.modulate.a = 0.0
	content.create_tween().tween_property(content, "modulate:a", 1.0, 0.2)


func _show_pick() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.add_child(UI.label("WAVE %d CLEARED!" % wave, 54, UI.ORANGE))
	box.add_child(UI.label("Choose an upgrade", 28))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var icons := {"rapid": UI.FLAME, "power": UI.FIREBALL, "multi": UI.SEED, "pierce": UI.BLUE_FLAME,
		"speed": UI.PUMPKIN, "heart": UI.HEART, "heal": UI.HEART}
	for i in offers.size():
		var id: String = offers[i]
		var card := UI.button("", pick.bind(i), Vector2(minf(300.0, (view.x - 120.0) / 3.0), 300.0))
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 12)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(v)
		var ic := UI.icon(icons[id], 84.0)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		v.add_child(UI.label(Rules.UPGRADES[id].name, 30, UI.ORANGE))
		var d := UI.label(Rules.UPGRADES[id].desc, 22)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = 220.0
		v.add_child(d)
		if not DisplayServer.is_touchscreen_available():
			v.add_child(UI.label("[%d]" % (i + 1), 20, Color(1, 1, 1, 0.5)))
		row.add_child(card)
	_open_overlay(box)


func set_paused() -> void:
	state = "paused"
	_release_input()
	var p := UI.panel(Vector2(460, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	v.add_child(UI.label("PAUSED", 56, UI.ORANGE))
	v.add_child(UI.button("RESUME", resume))
	var mute := UI.button("SOUND: OFF" if Save.muted else "SOUND: ON", func(): pass)
	mute.pressed.connect(func():
		Music.toggle_mute()
		mute.text = "SOUND: OFF" if Save.muted else "SOUND: ON")
	v.add_child(mute)
	v.add_child(UI.button("MAIN MENU", _to_menu))
	_open_overlay(p)


func resume() -> void:
	if state != "paused":
		return
	close_overlay()
	state = "play"


func _show_over(best: bool) -> void:
	var p := UI.panel(Vector2(520, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UI.label("GAME OVER", 60, Color("e8492f")))
	v.add_child(UI.label("Score  %d" % score, 38))
	v.add_child(UI.label("Reached wave %d" % wave, 28))
	if best:
		v.add_child(UI.label("NEW BEST!", 34, UI.GOLD))
	else:
		v.add_child(UI.label("Best  %d" % Save.best_score, 26, Color(1, 1, 1, 0.7)))
	var c := HBoxContainer.new()
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(UI.coin_icon())
	c.add_child(UI.label("  +%d coins" % coins_total, 30, UI.GOLD))
	v.add_child(c)
	v.add_child(UI.button("PLAY AGAIN", func(): get_tree().reload_current_scene()))
	v.add_child(UI.button("UPGRADES & MENU", _to_menu))
	_open_overlay(p, 0.5)


func _to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


## On-screen buttons for touch play; drawn only, input is read in _unhandled_input.
class Arrows extends Control:
	func _draw() -> void:
		var y := size.y - 110.0
		_button(Vector2(95.0, y), Vector2.LEFT)
		_button(Vector2(255.0, y), Vector2.RIGHT)
		_button(Vector2(size.x - 115.0, y), Vector2.UP)

	func _button(c: Vector2, d: Vector2) -> void:
		var r := 62.0
		draw_circle(c, r, Color(0, 0, 0, 0.35))
		draw_arc(c, r, 0.0, TAU, 48, Color(1, 0.6, 0.2, 0.6), 4.0)
		var side := d.orthogonal()
		draw_colored_polygon(PackedVector2Array([c + d * 26.0, c - d * 18.0 + side * 24.0, c - d * 18.0 - side * 24.0]), Color(1, 0.85, 0.6, 0.85))


## A ghost's slow green orb. Shoot it down or get out of its way.
class Bolt extends Node2D:
	var vel := Vector2.ZERO
	var life := 4.0

	func _ready() -> void:
		var sp := Sprite2D.new()
		sp.texture = UI.tex(UI.ORB)
		sp.scale = Vector2.ONE * 34.0 / (UI.ORB[1] as Rect2).size.y
		sp.self_modulate = Color(0.55, 1.4, 0.55)
		add_child(sp)


## A coin dropped by a kill: it bounces, rests on the grass and fades after COIN_LIFE seconds.
class Coin extends Node2D:
	var vel := Vector2.ZERO
	var value := 1.0
	var life := COIN_LIFE

	func step(delta: float, ground_y: float) -> void:
		life -= delta
		vel.y += GRAVITY * 0.5 * delta
		position += vel * delta
		if position.y > ground_y - 14.0:
			position.y = ground_y - 14.0
			vel = Vector2(vel.x * 0.5, -vel.y * 0.35) if absf(vel.y) > 60.0 else Vector2.ZERO
		visible = life > 1.5 or fmod(life, 0.2) < 0.12
		queue_redraw()

	func _draw() -> void:
		var r := 11.0 + sin(life * 6.0) * 1.0
		draw_circle(Vector2.ZERO, r + 2.5, Color("7a4a00"))
		draw_circle(Vector2.ZERO, r, UI.GOLD)
		draw_circle(Vector2(-3, -3), r * 0.35, Color(1, 1, 0.85, 0.8))
