extends Node
## Autoload "Save": coins, records and shop levels, kept in user:// (IndexedDB on web).

var path := "user://save.cfg"
var coins := 0
var best_score := 0
var best_wave := 0
var seen_help := false
var muted := false
var shop := {}


func _ready() -> void:
	load_data()


func load_data() -> void:
	coins = 0
	best_score = 0
	best_wave = 0
	seen_help = false
	muted = false
	shop = {}
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return
	# A damaged or hand-edited file must not crash the game: coerce every value.
	coins = maxi(0, int(c.get_value("p", "coins", 0)))
	best_score = maxi(0, int(c.get_value("p", "best_score", 0)))
	best_wave = maxi(0, int(c.get_value("p", "best_wave", 0)))
	seen_help = bool(c.get_value("p", "seen_help", false))
	muted = bool(c.get_value("p", "muted", false))
	var s = c.get_value("p", "shop", {})
	if s is Dictionary:
		for id in Rules.SHOP:
			shop[id] = clampi(int(s.get(id, 0)), 0, Rules.SHOP[id].costs.size())


func save_data() -> void:
	var c := ConfigFile.new()
	c.set_value("p", "coins", coins)
	c.set_value("p", "best_score", best_score)
	c.set_value("p", "best_wave", best_wave)
	c.set_value("p", "seen_help", seen_help)
	c.set_value("p", "muted", muted)
	c.set_value("p", "shop", shop)
	c.save(path)


## Returns true when this run beat the best score.
func record_run(score: int, wave: int) -> bool:
	var best := score > best_score
	best_score = maxi(best_score, score)
	best_wave = maxi(best_wave, wave)
	save_data()
	return best


func buy(id: String) -> bool:
	var level: int = shop.get(id, 0)
	var cost := Rules.shop_cost(id, level)
	if cost < 0 or coins < cost:
		return false
	coins -= cost
	shop[id] = level + 1
	save_data()
	return true
