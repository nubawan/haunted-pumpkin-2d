class_name Seed
extends Node2D
## A pumpkin seed shot. Its look grows with damage: seed, flame, blue flame, orb.

const LIFE := 1.6

var vel := Vector2.ZERO
var damage := 1
var pierce := 0
var life := LIFE
var hit_ids := {}
var sprite := Sprite2D.new()
var spin := 0.0


func setup(pos: Vector2, dir: Vector2, speed: float, dmg: int, prc: int) -> Seed:
	position = pos
	vel = dir * speed
	damage = dmg
	pierce = prc
	var art: Array = UI.SEED
	var height := 24.0
	if dmg >= 4:
		art = UI.ORB
		height = 34.0
	elif dmg == 3:
		art = UI.BLUE_FLAME
		height = 34.0
	elif dmg == 2:
		art = UI.FLAME
		height = 32.0
	sprite.texture = UI.tex(art)
	sprite.scale = Vector2.ONE * height / (art[1] as Rect2).size.y
	if art == UI.SEED:
		spin = 12.0
	else:
		sprite.rotation = dir.angle() - PI / 2.0  # flame tip trails behind
	add_child(sprite)
	return self


## Returns false when the seed should be removed.
func step(delta: float) -> bool:
	position += vel * delta
	sprite.rotation += spin * delta
	life -= delta
	return life > 0.0
