extends Node2D
## 固定画布上的四层远景。相机参数是可见区域左上角的世界坐标。

const Painter := preload("res://rooms/art/old_city_painter.gd")
const DEPTHS := [0.0, 0.045, 0.14, 0.34]
static var _panorama: Array[Texture2D] = []
var _layers: Array[Sprite2D] = []


func _ready() -> void:
	if _panorama.is_empty():
		_panorama = Painter.new().paint()
	for texture in _panorama:
		var layer := Sprite2D.new()
		layer.centered = false
		layer.texture = texture
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(layer)
		_layers.append(layer)


func set_scroll(offset: Vector2) -> void:
	for i in _layers.size():
		var depth: float = DEPTHS[i]
		var layer := _layers[i]
		var limit := layer.texture.get_width() - 640
		layer.position = Vector2(-clampi(roundi(offset.x * depth), 0, limit), -roundi(offset.y * depth))
