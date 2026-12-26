extends RefCounted
## 射线从肩部起算，近身的受击区和贴脸的墙不能被伸出去的枪管跳过。
const Hurtbox = preload("res://combat/hurtbox.gd")
const TERRAIN := 1
const HURTBOX := 32
const RANGE := 336.0
const ASSIST := 15.0 * PI / 180.0
const SHOULDER := Vector2(0, -31)


class Shot:
	var origin: Vector2
	var axis: Vector2
	var end: Vector2
	var enemy: bool
	var damage := 0
	var stone := false


static func terrain_end(space: PhysicsDirectSpaceState2D, start: Vector2, end: Vector2) -> Vector2:
	var wall := space.intersect_ray(PhysicsRayQueryParameters2D.create(start, end, TERRAIN))
	return end if wall.is_empty() else wall.position


static func assist(space: PhysicsDirectSpaceState2D, origin: Vector2, facing: int,
		opponents: Array[Hurtbox]) -> float:
	# 优先同层最近目标，瞄准区落在胸腹。只准许朝前的小角度调整。
	var nearest := RANGE
	var aim := 0.0
	for target in opponents:
		if target.hp <= 0:
			continue
		var gap := target.global_position - origin
		var ahead := gap.x * facing
		if ahead <= 0.0 or gap.length() > nearest:
			continue
		var angle := 0.0 if absf(gap.y) <= 12.0 else clampf(atan2(gap.y, ahead), -ASSIST, ASSIST)
		var dy := tan(angle) * ahead
		if absf(gap.y - dy) > 16.0:
			continue
		var point := origin + Vector2(gap.x, dy)
		if not terrain_end(space, origin, point).is_equal_approx(point):
			continue
		nearest = gap.length()
		aim = angle
	return aim


static func fire(source: Hurtbox, origin: Vector2, axis: Vector2, power: int) -> Shot:
	var shot := Shot.new()
	shot.origin = origin
	shot.axis = axis
	shot.end = origin + axis * RANGE
	shot.enemy = source.side == Hurtbox.Side.GUARD
	var query := PhysicsRayQueryParameters2D.create(origin, shot.end, TERRAIN | HURTBOX)
	query.collide_with_areas = true
	query.hit_from_inside = true
	var skip: Array[RID] = [source.get_rid()]
	var space := source.get_world_2d().direct_space_state
	while true:
		query.exclude = skip
		var contact := space.intersect_ray(query)
		if contact.is_empty():
			break
		var target := contact.collider as Hurtbox
		if target and (target.side == source.side or target.hp == 0):
			skip.append(target.get_rid())
			continue
		shot.end = contact.position
		shot.stone = target == null
		if target:
			shot.damage = target.receive(power, 1 if axis.x >= 0 else -1, false, true)
		break
	return shot
