## 天空层：放在 CanvasLayer 下的全屏 Control。
## Control 的 _draw 坐标就是屏幕空间，天然不受相机变换影响，
## 因此视差星星和深空底色直接按"期望屏幕位置"绘制即可。
class_name SkyLayer
extends Control

## 深空底色
@export var bg_color: Color = Color(0.012, 0.02, 0.045, 1.0)
## 星星闪烁速度
@export var twinkle_speed: float = 2.0

## 视差层配置：parallax 越小越"远"（移动越慢）
const LAYERS: Array[Dictionary] = [
	{"parallax": 0.15, "tile": 260.0, "count": 14, "r_min": 0.6, "r_max": 1.2,
		"color": Color(0.55, 0.60, 0.80, 0.45), "seed": 11},
	{"parallax": 0.35, "tile": 220.0, "count": 10, "r_min": 0.9, "r_max": 1.8,
		"color": Color(0.75, 0.82, 1.00, 0.65), "seed": 23},
	{"parallax": 0.65, "tile": 200.0, "count": 7,  "r_min": 1.2, "r_max": 2.4,
		"color": Color(0.95, 0.97, 1.00, 0.90), "seed": 37},
]


func _ready() -> void:
	# 纯背景，不挡任何鼠标输入
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	# 视差 + 闪烁需要每帧重绘
	queue_redraw()


func _draw() -> void:
	var screen_size: Vector2 = get_viewport().get_visible_rect().size

	# ---- 深空底色（铺满屏幕） ----
	draw_rect(Rect2(Vector2.ZERO, screen_size), bg_color)

	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var cam_pos: Vector2 = cam.global_position
	var time := float(Time.get_ticks_msec()) / 1000.0
	var margin: float = 8.0

	# ---- 三层视差星野 ----
	# 屏幕位置 S = 层坐标 - cam*parallax；每层只绘制覆盖屏幕的 tile 格
	for layer in LAYERS:
		var parallax: float = layer["parallax"]
		var tile: float = layer["tile"]
		var count: int = layer["count"]
		var base_color: Color = layer["color"]
		var seed_i: int = layer["seed"]
		var lo: Vector2 = cam_pos * parallax - Vector2(margin, margin)
		var hi: Vector2 = lo + screen_size + Vector2(margin, margin) * 2.0
		var tx_min: int = int(floor(lo.x / tile))
		var tx_max: int = int(floor(hi.x / tile))
		var ty_min: int = int(floor(lo.y / tile))
		var ty_max: int = int(floor(hi.y / tile))
		for ty in range(ty_min, ty_max + 1):
			for tx in range(tx_min, tx_max + 1):
				# 用 tile 坐标做确定性种子：同一格子永远生成同一批星星，无需存储
				var base: int = tx * 374761393 + ty * 668265263 + seed_i * 977
				for i in count:
					var rx: float = _rand01(base + i * 3)
					var ry: float = _rand01(base + i * 3 + 1)
					var rr: float = _rand01(base + i * 3 + 2)
					var star: Vector2 = Vector2(tx, ty) * tile + Vector2(rx, ry) * tile
					var sp: Vector2 = star - cam_pos * parallax
					# 闪烁：每颗星相位不同
					var tw: float = 0.72 + 0.28 * sin(time * twinkle_speed + rr * TAU)
					var radius: float = lerpf(layer["r_min"], layer["r_max"], rr)
					draw_circle(sp, radius, Color(base_color.r, base_color.g, base_color.b, base_color.a * tw))


## 确定性伪随机 [0,1)：同一整数输入永远返回同一结果（星空不跳动）
func _rand01(n: int) -> float:
	var s := sin(float(n)) * 43758.5453
	return s - floor(s)