## 波次导演：倒计时 + 定时刷一波敌人 + 顶部倒计时提示。
## 波次参数（时长/每波数量/间隔/出生范围）优先从外部配置读取：
##   res://resources/levels/level_config.json（经 LevelConfig autoload）
## 配置缺失时沿用下方检查器默认值。字段说明见 docs/关卡配置说明.md。
## - 倒计时 total_time（默认 60）从游戏开始计时
## - 剩余 warn_time（默认 15）秒时，HUD 顶部居中显示"还剩 X 秒"
## - 倒计时开始后每 wave_interval（默认 10）秒刷一波，每波 enemies_per_wave（默认 20）个，
##   坐标在 spawn_area（默认与 Background 世界范围一致）内随机
## - 倒计时归零：停止刷怪，提示变为"时间到！"
class_name WaveDirector
extends Node

@export_group("倒计时")
## 总倒计时（秒）
@export var total_time: float = 60.0
## 剩余多少秒时开始显示顶部提示
@export var warn_time: float = 15.0

@export_group("敌人波次")
## 要实例化的敌人场景（enemy.tscn）
@export var enemy_scene: PackedScene
## 刷波间隔（秒）
@export var wave_interval: float = 10.0
## 每波数量
@export var enemies_per_wave: int = 20
## 敌人挂载的父节点（默认 main.tscn 里的 Enemies 节点）
@export var spawn_parent_path: NodePath = NodePath("../Enemies")
## 随机出生范围（与 Background 的 world_size 对应）
@export var spawn_area: Rect2 = Rect2(-800.0, -500.0, 1600.0, 1000.0)

var _elapsed: float = 0.0
var _next_wave: float = 0.0
var _time_left: float = 0.0
var _running: bool = false
var _label: Label = null


func _ready() -> void:
	_load_level_config()
	_elapsed = 0.0
	_next_wave = 0.0
	_time_left = total_time
	_running = true
	_create_label()


## 从 LevelConfig autoload 读取外部关卡配置，覆盖检查器默认值。
## 未注册 autoload 或配置文件缺失时保持默认值，游戏照常运行。
func _load_level_config() -> void:
	var cfg := get_node_or_null("/root/LevelConfig")
	if cfg == null:
		return
	total_time = cfg.total_time()
	warn_time = cfg.warn_time()
	wave_interval = cfg.wave_interval()
	enemies_per_wave = cfg.enemies_per_wave()
	spawn_area = cfg.spawn_area(spawn_area)
	# 配置可指定敌人场景（以后每关用不同敌人类型时使用）
	var scene_path: String = cfg.enemy_scene_path()
	if scene_path != "" and ResourceLoader.exists(scene_path):
		var ps := load(scene_path) as PackedScene
		if ps != null:
			enemy_scene = ps


func _physics_process(delta: float) -> void:
	if not _running:
		return
	_elapsed += delta
	_time_left = maxf(total_time - _elapsed, 0.0)

	# 到点刷怪；用 while 防止卡顿掉帧时一次漏掉多波
	while _time_left > 0.0 and _elapsed >= _next_wave:
		_spawn_wave()
		_next_wave += wave_interval

	_update_label()

	if _time_left <= 0.0:
		_running = false
		if _label:
			_label.text = "时间到！"
			_label.visible = true


## 在 HUD（CanvasLayer）下创建一个顶部居中的提示 Label
func _create_label() -> void:
	var hud: Node = get_node_or_null("../HUD")
	if hud == null:
		var cl := CanvasLayer.new()
		cl.name = "DirectorHUD"
		add_child(cl)
		hud = cl
	_label = Label.new()
	_label.name = "CountdownLabel"
	_label.text = ""
	_label.visible = false
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override("outline_size", 6)
	hud.add_child(_label)
	# 顶部居中：水平居中锚点，距顶 12px
	_label.anchor_left = 0.5
	_label.anchor_right = 0.5
	_label.offset_left = -300.0
	_label.offset_right = 300.0
	_label.offset_top = 12.0
	_label.offset_bottom = 52.0


func _update_label() -> void:
	if _label == null:
		return
	if _time_left <= warn_time and _time_left > 0.0:
		_label.text = "还剩 %d 秒" % int(ceilf(_time_left))
		_label.visible = true
	elif _time_left > 0.0:
		_label.visible = false


func _spawn_wave() -> void:
	var parent: Node = get_node_or_null(spawn_parent_path)
	if parent == null or enemy_scene == null:
		push_warning("WaveDirector: 缺少 enemy_scene 或父节点 %s" % str(spawn_parent_path))
		return
	for _i in enemies_per_wave:
		var e: Node2D = enemy_scene.instantiate()
		parent.add_child(e)
		e.global_position = Vector2(
			randf_range(spawn_area.position.x, spawn_area.end.x),
			randf_range(spawn_area.position.y, spawn_area.end.y))
		# 让巡逻反弹边界跟随机出生范围一致，怪不会挤在旧的小边界里
		if e is Enemy:
			(e as Enemy).world_bounds = spawn_area
