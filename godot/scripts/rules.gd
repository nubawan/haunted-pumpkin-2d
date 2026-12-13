class_name Rules
extends RefCounted
## Pure game numbers: waves, enemies, upgrades, shop. No nodes, so tests can call it directly.

const ENEMY := {
	"zombie": {"speed": 85.0, "radius": 40.0, "score": 10, "coins": 1},
	"bat": {"speed": 130.0, "radius": 30.0, "score": 15, "coins": 1},
	"ghost": {"speed": 80.0, "radius": 36.0, "score": 20, "coins": 2},
	"boss": {"speed": 50.0, "radius": 80.0, "score": 150, "coins": 15},
}

const UPGRADES := {
	"rapid": {"name": "Rapid Fire", "desc": "Shoot 20% faster"},
	"power": {"name": "Power Seeds", "desc": "+1 damage per seed"},
	"multi": {"name": "Twin Seeds", "desc": "+1 seed per shot"},
	"pierce": {"name": "Piercing Flame", "desc": "Seeds pass through +1 monster"},
	"speed": {"name": "Quick Roll", "desc": "Move 15% faster"},
	"heart": {"name": "Thick Rind", "desc": "+1 max heart"},
	"heal": {"name": "Pumpkin Pie", "desc": "Refill all hearts"},
}

const SHOP := {
	"hp": {"name": "Extra Heart", "desc": "+1 starting heart", "costs": [50, 120, 250]},
	"rate": {"name": "Quick Fuse", "desc": "Shoot 10% faster", "costs": [60, 140, 280]},
	"dmg": {"name": "Sharp Seeds", "desc": "+1 starting damage", "costs": [120, 360]},
	"coin": {"name": "Lucky Charm", "desc": "+25% coins", "costs": [40, 90, 180, 360]},
}

const MAX_SHOTS := 5
const MAX_PIERCE := 4
const MIN_FIRE_INTERVAL := 0.12
const MAX_SPEED := 660.0
const MAX_HEARTS := 8


static func wave_plan(n: int) -> Dictionary:
	var boss := n % 5 == 0
	var zombies := 2 + n
	if boss:
		zombies = zombies / 2
	return {
		"zombie": zombies,
		"bat": n / 2,
		"ghost": (n - 1) / 2 if n >= 3 else 0,
		"boss": 1 if boss else 0,
		"speed_mult": minf(1.0 + 0.06 * (n - 1), 2.2),
		"spawn_gap": maxf(0.35, 1.2 - 0.05 * n),
	}


static func enemy_hp(kind: String, n: int) -> int:
	# 18% tougher per wave, so per-wave upgrades cannot outgrow the monsters forever.
	var base: float = {"zombie": 2.0, "bat": 1.0, "ghost": 3.0, "boss": 25.0}.get(kind, 1.0)
	return maxi(1, roundi(base * pow(1.18, n - 1)))


static func base_stats(shop: Dictionary) -> Dictionary:
	var max_hp: int = 3 + int(shop.get("hp", 0))
	return {
		"max_hp": max_hp,
		"hp": max_hp,
		"damage": 1 + int(shop.get("dmg", 0)),
		"fire_interval": 0.55 * pow(0.9, int(shop.get("rate", 0))),
		"shots": 1,
		"pierce": 0,
		"speed": 330.0,
		"coin_mult": 1.0 + 0.25 * int(shop.get("coin", 0)),
	}


static func apply_upgrade(s: Dictionary, id: String) -> void:
	match id:
		"rapid": s.fire_interval = maxf(MIN_FIRE_INTERVAL, s.fire_interval * 0.8)
		"power": s.damage += 1
		"multi": s.shots = mini(MAX_SHOTS, s.shots + 1)
		"pierce": s.pierce = mini(MAX_PIERCE, s.pierce + 1)
		"speed": s.speed = minf(MAX_SPEED, s.speed * 1.15)
		"heart":
			s.max_hp += 1
			s.hp += 1
		"heal": s.hp = s.max_hp


## Three different upgrades that still do something for these stats.
static func offer(s: Dictionary, rng: RandomNumberGenerator) -> Array:
	var pool := []
	for id in UPGRADES:
		var useless: bool = (id == "multi" and s.shots >= MAX_SHOTS) \
			or (id == "pierce" and s.pierce >= MAX_PIERCE) \
			or (id == "rapid" and s.fire_interval <= MIN_FIRE_INTERVAL) \
			or (id == "speed" and s.speed >= MAX_SPEED) \
			or (id == "heal" and s.hp >= s.max_hp) \
			or (id == "heart" and s.max_hp >= MAX_HEARTS)
		if not useless:
			pool.append(id)
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return pool.slice(0, 3)


## Cost of the next level, or -1 when the item is maxed.
static func shop_cost(id: String, level: int) -> int:
	var costs: Array = SHOP[id].costs
	return costs[level] if level < costs.size() else -1
