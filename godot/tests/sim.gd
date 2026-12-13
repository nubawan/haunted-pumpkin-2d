extends Node
## Balance check: the autoplay bot plays 5 runs at fixed steps; prints wave and minutes at death.

func _ready() -> void:
	Save.path = "user://sim_save.cfg"
	Save.load_data()
	for run in 4:
		var g = load("res://scenes/game.tscn").instantiate()
		add_child(g)
		g.set_process(false)
		g.autoplay = true
		var t := 0.0
		while g.state != "over" and t < 900.0:
			g.step(1.0 / 20.0)
			t += 1.0 / 20.0
		print("run %d: wave %d, %.1f min, score %d, coins %d, stats %s" % [run, g.wave, t / 60.0, g.score, g.coins_total, g.stats])
		g.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path))
	get_tree().quit()
