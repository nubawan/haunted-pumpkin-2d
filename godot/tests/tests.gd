extends Node
## Headless test run: godot --headless --path godot res://tests/tests.tscn
## Exit code 0 = all passed. Each test_* drives the real game scene with fixed time steps.

const DT := 1.0 / 60.0
var passes := 0
var fails := 0


func _ready() -> void:
	Save.path = "user://test_save.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path))
	Save.load_data()
	for m in get_method_list():
		if m.name.begins_with("test_"):
			print("- ", m.name)
			# A script error aborts the test and returns null: count that as a failure.
			if await call(m.name) != true:
				fails += 1
				printerr("  CRASHED: ", m.name)
	print("passed %d, failed %d" % [passes, fails])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path))
	get_tree().quit(1 if fails > 0 else 0)


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
	else:
		fails += 1
		printerr("  FAIL: ", msg)


## A game with wave 1 started but nothing spawned, so each test places its own monsters.
func make_game() -> Node:
	var g = load("res://scenes/game.tscn").instantiate()
	add_child(g)
	g.set_process(false)
	g.set_process_unhandled_input(false)
	g.to_spawn = ["zombie"]  # one spawn that never comes, so the wave does not end by itself
	g.spawn_timer = INF
	for e in g.enemies.duplicate():
		g.remove_enemy(e)
	return g


func run(g, seconds: float) -> void:
	for i in int(seconds / DT):
		g.step(DT)


func touch(g, pos: Vector2, pressed: bool, index := 0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.position = pos
	ev.pressed = pressed
	ev.index = index
	g._unhandled_input(ev)


func done(g) -> void:
	g.queue_free()
	await get_tree().process_frame


# --- rules -----------------------------------------------------------------

func test_wave_plan_grows() -> bool:
	var p1 := Rules.wave_plan(1)
	check(p1.zombie == 3 and p1.bat == 0 and p1.ghost == 0 and p1.boss == 0, "wave 1 is 3 zombies only: %s" % p1)
	var p4 := Rules.wave_plan(4)
	check(p4.bat == 2 and p4.ghost == 1, "wave 4 has bats and a ghost: %s" % p4)
	check(Rules.wave_plan(5).boss == 1 and Rules.wave_plan(6).boss == 0, "boss every 5th wave")
	check(Rules.wave_plan(200).speed_mult <= 2.2, "speed is capped")
	return true


func test_upgrades_cap_and_heal() -> bool:
	var s := Rules.base_stats({})
	for i in 10:
		Rules.apply_upgrade(s, "multi")
	check(s.shots == Rules.MAX_SHOTS, "shots capped at %d, got %d" % [Rules.MAX_SHOTS, s.shots])
	s.hp = 1
	Rules.apply_upgrade(s, "heart")
	check(s.max_hp == 4 and s.hp == 2, "heart adds max and current hp")
	Rules.apply_upgrade(s, "heal")
	check(s.hp == s.max_hp, "pie refills hearts")
	return true


func test_offer_skips_useless_upgrades() -> bool:
	var s := Rules.base_stats({})
	s.shots = Rules.MAX_SHOTS
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 50:
		var o := Rules.offer(s, rng)
		check(o.size() == 3 and not ("multi" in o) and not ("heal" in o), "offer %s" % [o])
		check(o[0] != o[1] and o[1] != o[2] and o[0] != o[2], "offer has 3 different cards")
	return true


func test_shop_stats_and_costs() -> bool:
	var s := Rules.base_stats({"hp": 2, "coin": 1})
	check(s.max_hp == 5 and is_equal_approx(s.coin_mult, 1.25), "shop levels feed starting stats")
	check(Rules.shop_cost("dmg", 2) == -1, "maxed item has no cost")
	return true


# --- save ------------------------------------------------------------------

func test_save_roundtrip_and_buy() -> bool:
	Save.coins = 100
	Save.shop = {"hp": 0}
	Save.save_data()
	check(Save.buy("hp"), "buy with enough coins")
	Save.load_data()
	check(Save.coins == 100 - Rules.shop_cost("hp", 0) and Save.shop.hp == 1, "purchase persisted: coins %d shop %s" % [Save.coins, Save.shop])
	Save.coins = 1
	check(not Save.buy("hp"), "cannot buy without coins")
	return true


func test_corrupt_save_falls_back_to_defaults() -> bool:
	var f := FileAccess.open(Save.path, FileAccess.WRITE)
	f.store_string("[p]\ncoins=\"lots\"\nshop=[1,2\n")
	f.close()
	Save.load_data()
	check(Save.coins == 0, "garbage coins become 0, got %s" % Save.coins)
	Save.coins = 0
	Save.shop = {}
	Save.save_data()
	return true


# --- gameplay (bugs from the Unity version stay fixed) ---------------------

func test_bat_contact_hurts_player() -> bool:
	var g = make_game()
	var hp: int = g.stats.hp
	g.fire_timer = INF  # no shooting, so the bat reaches the pumpkin
	g.spawn_enemy("bat", g.player.position + Vector2(120, -20))
	run(g, 6.0)
	check(g.stats.hp == hp - 1, "bat hit should cost 1 heart: %d -> %d" % [hp, g.stats.hp])
	check(g.enemies.is_empty(), "bat bursts on contact")
	await done(g)
	return true


func test_zombie_keeps_hurting_after_iframes() -> bool:
	var g = make_game()
	var hp: int = g.stats.hp
	g.fire_timer = 999.0  # no shooting, so the zombie survives
	g.spawn_enemy("zombie", g.player.position + Vector2(70, 0))
	run(g, 3.0)
	check(g.stats.hp <= hp - 2, "zombie staying close keeps hurting: %d -> %d" % [hp, g.stats.hp])
	await done(g)
	return true


func test_held_touch_keeps_moving() -> bool:
	var g = make_game()
	var x0: float = g.player.position.x
	touch(g, Vector2(80, g.view.y - 80), true)  # left arrow, then finger rests
	run(g, 0.5)
	check(g.player.position.x < x0 - 100.0, "held left arrow moves left: %f -> %f" % [x0, g.player.position.x])
	touch(g, Vector2(80, g.view.y - 80), false)
	var x1: float = g.player.position.x
	run(g, 0.3)
	check(is_equal_approx(g.player.position.x, x1), "release stops")
	await done(g)
	return true


func test_focus_loss_releases_touch_and_pauses() -> bool:
	var g = make_game()
	touch(g, Vector2(250, g.view.y - 80), true)  # right button
	g._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(g.state == "paused", "losing focus pauses")
	g.resume()
	var x0: float = g.player.position.x
	run(g, 0.3)
	check(is_equal_approx(g.player.position.x, x0), "a touch lost with focus must not keep moving")
	await done(g)
	return true


func test_missed_seed_is_freed() -> bool:
	var g = make_game()
	g.fire_timer = 999.0
	g.fire_seed(g.player.position, Vector2.UP)
	check(g.seeds.size() == 1, "fired a seed")
	run(g, 3.0)
	check(g.seeds.is_empty(), "seeds that hit nothing are removed, left: %d" % g.seeds.size())
	await done(g)
	return true


func test_idle_pumpkin_does_not_shoot() -> bool:
	var g = make_game()
	var e = g.spawn_enemy("zombie", g.player.position + Vector2(500, 0))
	e.speed = 0.0
	run(g, 2.0)
	check(g.seeds.is_empty() and g.enemies.size() == 1, "no aim, no shots: the player does the aiming")
	await done(g)
	return true


func test_held_aim_fires_toward_finger() -> bool:
	var g = make_game()
	var aim := Vector2(g.view.x / 2.0 + 300.0, 200.0)
	touch(g, aim, true, 3)
	run(g, 0.3)
	check(g.seeds.size() >= 1, "holding a finger fires")
	if not g.seeds.is_empty():
		var want: Vector2 = (aim - g.seeds[0].position).normalized()
		check(g.seeds[0].vel.normalized().dot(want) > 0.98, "seed flies at the finger")
	touch(g, aim, false, 3)
	run(g, 2.0)
	check(g.seeds.is_empty(), "release stops firing")
	await done(g)
	return true


func test_aiming_at_zombie_kills_it() -> bool:
	var g = make_game()
	var e = g.spawn_enemy("zombie", g.player.position + Vector2(400, 0))
	e.speed = 0.0
	g.step(DT)
	touch(g, e.position, true, 2)
	run(g, 3.0)
	check(g.enemies.is_empty() and g.score > 0, "aimed seeds kill and score")
	await done(g)
	return true


func walk_into_zombie(do_jump: bool) -> int:
	var g = make_game()
	var hp: int = g.stats.hp
	var e = g.spawn_enemy("zombie", g.player.position + Vector2(130, 0))
	e.speed = 0.0
	g.step(DT)
	if do_jump:
		g.jump()
	g.touch_dirs[9] = 1.0
	run(g, 0.75)
	var lost: int = hp - g.stats.hp
	await done(g)
	return lost


func test_jump_clears_zombie() -> bool:
	check(await walk_into_zombie(false) == 1, "control: running into a zombie hurts")
	check(await walk_into_zombie(true) == 0, "jumping over it does not")
	return true


func test_stomp_damages_and_bounces() -> bool:
	var g = make_game()
	var hp: int = g.stats.hp
	var e = g.spawn_enemy("zombie", Vector2(g.player.position.x, g.ground_y - 60.0))
	e.speed = 0.0
	g.player.position.y = e.position.y - 95.0  # start in the air, so the zombie never sits on the pumpkin
	g.player_vy = 400.0
	for i in 10:
		g.step(DT)
	check(g.enemies.is_empty(), "landing on a wave-1 zombie kills it")
	check(g.stats.hp == hp, "stomping does not hurt")
	check(g.player_vy < 0.0, "pumpkin bounces up off the stomp")
	await done(g)
	return true


func bat_dive_hits(dodge: bool) -> int:
	var g = make_game()
	var hp: int = g.stats.hp
	var b = g.spawn_enemy("bat", g.player.position + Vector2(200, -300))
	var waited := 0.0
	while b.mode != "dive" and waited < 6.0:
		g.step(DT)
		waited += DT
	if dodge:
		g.touch_dirs[9] = -1.0
	run(g, 1.5)
	var lost: int = hp - g.stats.hp
	await done(g)
	return lost


func test_bat_dive_can_be_dodged() -> bool:
	check(await bat_dive_hits(false) == 1, "control: standing still under a dive hurts")
	check(await bat_dive_hits(true) == 0, "running after the dive starts dodges it")
	return true


func test_ghost_shoots_bolts() -> bool:
	var g = make_game()
	var hp: int = g.stats.hp
	var gh = g.spawn_enemy("ghost", g.player.position + Vector2(380, -120))
	gh.speed = 0.0
	var seen := false
	for i in int(5.0 / DT):
		g.step(DT)
		seen = seen or not g.bolts.is_empty()
	check(seen, "ghost fires a bolt")
	check(g.stats.hp < hp, "a bolt that reaches the pumpkin hurts")
	await done(g)
	return true


func test_coins_drop_and_must_be_picked_up() -> bool:
	var g = make_game()
	var e = g.spawn_enemy("zombie", g.player.position + Vector2(300, 0))
	g.kill_enemy(e, true)
	check(g.coins_run == 0.0 and g.pickups.size() == 1, "kill drops a coin instead of paying at once")
	g.touch_dirs[9] = 1.0
	run(g, 1.5)
	check(g.coins_run > 0.0 and g.pickups.is_empty(), "walking over the coin collects it")
	g.touch_dirs.clear()
	var e2 = g.spawn_enemy("zombie", g.player.position + Vector2(-400, 0))
	var c0: float = g.coins_run
	g.kill_enemy(e2, true)
	run(g, 7.0)
	check(g.pickups.is_empty() and g.coins_run == c0, "an ignored coin fades away")
	await done(g)
	return true


func test_wave_clear_banks_coins_and_offers_upgrade() -> bool:
	var g = make_game()
	var coins0 := Save.coins
	g.to_spawn.clear()
	var e = g.spawn_enemy("ghost", g.player.position + Vector2(300, -60))
	g.kill_enemy(e, true)
	g.step(DT)
	check(g.state == "pick" and g.offers.size() == 3, "cleared wave offers 3 upgrades, state %s" % g.state)
	check(Save.coins > coins0, "coins banked and saved at wave end")
	g.pick(0)
	check(g.state == "play" and g.wave == 2, "picking starts wave 2")
	await done(g)
	return true


func test_game_over_saves_record() -> bool:
	var g = make_game()
	Save.best_wave = 0
	g.stats.hp = 1
	g.hurt_player()
	check(g.state == "over", "last heart lost ends the run")
	check(Save.best_wave >= 1, "best wave saved")
	await done(g)
	return true


