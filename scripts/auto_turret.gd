## 自动炮塔：每隔 fire_rate 秒找到 "enemies" 组中最近的存活敌人，
## 朝它发射一颗 Bullet.tscn（直线飞行，不 homing）。
## 子弹统一从对象池取出；空格手动开火由 PlayerShip 调 fire_manual()。
class_name AutoTurret
extends Node2D

@export var bullet_scene: PackedScene
## 自动开火间隔（秒）
@export var fire_rate: float = 0.28
@export var bullet_speed: float = 500.0
@export var bullet_damage: float = 10.0
@export var bullet_lifetime: float = 2.5
## 子弹池初始大小
@export var pool_initial_size: int = 32
## 关闭后只能空格手动开火
@export var auto_fire: bool = true
@export var enemy_group: StringName = &"enemies"
## 炮口（子弹出生点），默认挂在 ShipVisual 下跟随机身旋转
@export var muzzle_path: NodePath = ^"../ShipVisual/Muzzle"

var pool: ObjectPool
var muzzle: Node2D

var _cooldown: float = 0.0


func _ready() -> void:
	assert(bullet_scene != null, "AutoTurret: 请先在检查器中设置 bullet_scene")
	muzzle = get_node_or_null(muzzle_path) as Node2D
	if muzzle == null:
		push_warning("AutoTurret: 找不到炮口 %s，改用自身位置" % String(muzzle_path))
		muzzle = self
	# 池挂在当前场景（原点）下，子弹局部坐标即世界坐标
	pool = ObjectPool.new(bullet_scene, pool_initial_size, get_tree().current_scene)


func _process(delta: float) -> void:
	_cooldown -= delta
	if auto_fire and _cooldown <= 0.0:
		var target := _find_nearest_enemy()
		if target != null:
			_fire_from(muzzle.global_position, muzzle.global_position.direction_to(target.global_position))
			_cooldown = fire_rate


## 最近存活敌人：遍历 enemies 组，跳过 is_alive() 为 false 的
func _find_nearest_enemy() -> Node2D:
	var nearest: Node2D = null
	var best_dist := INF
	for node in get_tree().get_nodes_in_group(enemy_group):
		var enemy := node as Node2D
		if enemy == null or not enemy.is_alive():
			continue
		var d := muzzle.global_position.distance_squared_to(enemy.global_position)
		if d < best_dist:
			best_dist = d
			nearest = enemy
	return nearest


## 手动开火（空格）：朝机头朝向发射
func fire_manual() -> void:
	_fire_from(muzzle.global_position, muzzle.global_transform.x.normalized())


func _fire_from(origin: Vector2, dir: Vector2) -> void:
	if dir == Vector2.ZERO or pool == null:
		return
	var bullet: Bullet = pool.acquire()
	bullet.setup(dir, bullet_speed, bullet_damage, &"enemies", pool, bullet_lifetime)
	bullet.global_position = origin
	bullet.modulate = Color(1.0, 0.92, 0.45)
