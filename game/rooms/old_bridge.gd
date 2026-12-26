extends Node2D
## All positions are in room coordinates. Art and collision share the same rectangles.

const City = preload("res://rooms/art/old_city.gd")
const BridgeArt = preload("res://rooms/bridge_art.gd")
const Beacon = preload("res://rooms/beacon.gd")

@export var stone: Array[Rect2i]
@export var wood: Array[Rect2i]
@export var guard_spawns: Array[Vector2i]
@onready var spawn: Marker2D = $Spawn
@onready var sentry_post: Marker2D = $SentryPost
@onready var beacon: Beacon = $Beacon
@onready var city: City = $Sky/City
@onready var width: int = stone.back().end.x


func _ready() -> void:
	var scenery: BridgeArt = $Scenery
	scenery.build(stone, wood)
	var walls := [Rect2i(-16, -100, 16, 500), Rect2i(width, -100, 16, 500)]
	for rect in stone + walls:
		_add_surface(rect, false)
	for rect in wood:
		_add_surface(rect, true)


func _add_surface(rect: Rect2i, pass_through: bool) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 4 if pass_through else 1
	body.collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.one_way_collision = pass_through
	body.position = Vector2(rect.position) + shape.size * 0.5
	body.add_child(collider)
	add_child(body)
