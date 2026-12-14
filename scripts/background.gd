## 临时背景根节点（纯代码搭建，后期可整体替换成贴图/TileMap）：
## 1. 子节点 SkyLayer（CanvasLayer + 全屏 Control）：代码绘制三层视差星空 + 深空底色
## 2. 本节点 _draw：世界坐标的淡网格 + 发光边界线，方便感知位置与尺度
## 3. _ready 时代码生成四堵 StaticBody2D 墙，飞船/敌人飞不出世界
class_name SpaceBackground
extends Node2D

@export_group("世界边界")
## 可玩区域尺寸（以原点为中心）
@export var world_size: Vector2 = Vector2(1900.0, 1200.0)
## 边界墙厚度（墙内侧面正好贴在 world_size 边缘上）
@export var wall_thickness: float = 60.0
## 是否生成物理边界墙
@export var build_walls: bool = true

@export_group("边界外观")
## 边框颜色
@export var border_color: Color = Color(0.35, 0.75, 1.0, 0.9)
## 网格间距（像素）
@export var grid_step: float = 200.0

## 天空层脚本（星空 + 底色）
const SKY_SCRIPT: Script = preload("res://scripts/sky_layer.gd")


func _ready() -> void:
	_build_sky()
	if build_walls:
		_build_walls()


## 代码生成天空层：CanvasLayer（layer=-1，垫在世界后面）+ 全屏 Control
func _build_sky() -> void:
	var sky_layer := CanvasLayer.new()
	sky_layer.name = "SkyLayer"
	sky_layer.layer = -1
	add_child(sky_layer)

	var stars := Control.new()
	stars.name = "Stars"
	stars.script = SKY_SCRIPT
	sky_layer.add_child(stars)
	stars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## 代码生成四堵墙：一个 StaticBody2D + 四个 RectangleShape2D。
## 墙内侧面与 world_size 边缘对齐，玩家（RigidBody2D）和敌人（CharacterBody2D）默认碰撞层都能撞上。
func _build_walls() -> void:
	var body := StaticBody2D.new()
	body.name = "Boundary"
	add_child(body)

	var hw: float = world_size.x * 0.5
	var hh: float = world_size.y * 0.5
	var t: float = wall_thickness
	# (中心位置, 矩形尺寸)：墙中心放在世界边缘外侧 t/2 处，内侧面正好贴边
	var walls: Array[Array] = [
		[Vector2(0.0, -hh - t * 0.5), Vector2(world_size.x + t * 2.0, t)],  # 上
		[Vector2(0.0,  hh + t * 0.5), Vector2(world_size.x + t * 2.0, t)],  # 下
		[Vector2(-hw - t * 0.5, 0.0), Vector2(t, world_size.y)],            # 左
		[Vector2( hw + t * 0.5, 0.0), Vector2(t, world_size.y)],            # 右
	]
	for w in walls:
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = w[1]
		col.shape = shape
		col.position = w[0]
		body.add_child(col)


func _process(_delta: float) -> void:
	# 闪烁星空在 SkyLayer 里自绘；这里只在边界外观需要时重绘
	queue_redraw()


func _draw() -> void:
	# ---- 世界内部淡网格（感知尺度与移动） ----
	var rect := Rect2(-world_size * 0.5, world_size)
	var grid_color := Color(border_color.r, border_color.g, border_color.b, 0.06)
	var x: float = rect.position.x + grid_step
	while x < rect.end.x:
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), grid_color, 1.0)
		x += grid_step
	var y: float = rect.position.y + grid_step
	while y < rect.end.y:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), grid_color, 1.0)
		y += grid_step

	# ---- 发光边界线 ----
	draw_rect(rect.grow(8.0), Color(border_color.r, border_color.g, border_color.b, 0.12), false, 12.0)
	draw_rect(rect, border_color, false, 3.0)
