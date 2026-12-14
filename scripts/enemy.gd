## 敌人 AI：状态机 WANDER / CHASE / ATTACK（enum + match 实现）。
## - WANDER：随机方向慢速移动，碰世界边界反弹
## - CHASE：朝最近玩家移动
## - ATTACK：停止移动，朝玩家发射子弹（速度 = 玩家子弹的 55%）
## 切换：进入 detection_radius → CHASE；进入 attack_range → ATTACK；
##       离开检测范围 → WANDER
## 敌人属性（血量/速度/射速等）优先从外部配置读取：
##   res://resources/levels/level_config.json（经 LevelConfig autoload）
## 配置缺失时沿用下方检查器默认值。字段说明见 docs/关卡配置说明.md。
class_name Enemy
extends CharacterBody2D

enum State { WANDER, CHASE, ATTACK }

@export var max_hp: int = 30
@export var wander_speed: float = 50.0
@export var chase_speed: float = 95.0
@export var detection_radius: float = 260.0
@export var attack_range: float = 170.0
@export var fire_rate: float = 1.2
## 玩家子弹 500 × 55% = 275
@export var bullet_speed: float = 275.0
@export var bullet_damage: float = 6.0
## 敌人子弹场景（与玩家共用 Bullet.tscn）
@export var bullet_scene: PackedScene
## 巡逻边界（世界坐标）
@export var world_bounds: Rect2 = Rect2(-560.0, -320.0, 1120.0, 640.0)

var state: State = State.WANDER
var hp: int = 0

var _player: Node2D = null
var _wander_dir: Vector2 = Vector2.RIGHT
var _wander_timer: float = 0.0
var _fire_timer: float = 0.0
var _bullet_pool: ObjectPool = null


func _ready() -> void:
	_apply_level_config()
	hp = max_hp
	add_to_group("enemies")
	_wander_dir = Vector2.from_angle(randf() * TAU)
	_wander_timer = randf_range(1.0, 3.0)
	if bullet_scene != null and get_tree().current_scene != null:
		_bullet_pool = ObjectPool.new(bullet_scene, 8, get_tree().current_scene)


## 从 LevelConfig autoload 读取敌人属性覆盖（每关可在 JSON 里配置）。
## 未注册 autoload 或 enemy 段缺失时保持场景检查器默认值。
func _apply_level_config() -> void:
	var cfg := get_node_or_null("/root/LevelConfig")
	if cfg == null:
		return
	var ec: Dictionary = cfg.enemy_config()
	if ec.is_empty():
		return
	max_hp = int(ec.get("max_hp", max_hp))
	wander_speed = float(ec.get("wander_speed", wander_speed))
	chase_speed = float(ec.get("chase_speed", chase_speed))
	detection_radius = float(ec.get("detection_radius", detection_radius))
	attack_range = float(ec.get("attack_range", attack_range))
	fire_rate = float(ec.get("fire_rate", fire_rate))
	bullet_speed = float(ec.get("bullet_speed", bullet_speed))
	bullet_damage = float(ec.get("bullet_damage", bullet_damage))


func is_alive() -> bool:
	return hp > 0


func take_damage(amount: float) -> void:
	if not is_alive():
		return
	hp -= int(round(amount))
	if hp <= 0:
		_die()


## 死亡：隐藏 + 关碰撞，但留在 enemies 组里（AutoTurret 用 is_alive() 跳过）
func _die() -> void:
	hide()
	velocity = Vector2.ZERO
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null:
		# take_damage 可能来自子弹的 area_entered 信号回调，需延迟修改碰撞状态
		col.set_deferred("disabled", true)


func _physics_process(delta: float) -> void:
	if not is_alive():
		return
	_update_state()
	match state:
		State.WANDER:
			_state_wander(delta)
		State.CHASE:
			_state_chase()
		State.ATTACK:
			_state_attack(delta)
	move_and_slide()


## 状态切换
func _update_state() -> void:
	_player = get_tree().get_first_node_in_group("player") as Node2D
	if _player == null:
		state = State.WANDER
		return
	var dist := global_position.distance_to(_player.global_position)
	match state:
		State.WANDER:
			if dist <= detection_radius:
				state = State.CHASE
		State.CHASE:
			if dist > detection_radius:
				state = State.WANDER
			elif dist <= attack_range:
				state = State.ATTACK
		State.ATTACK:
			if dist > detection_radius:
				state = State.WANDER
			elif dist > attack_range:
				state = State.CHASE


func _state_wander(delta: float) -> void:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_dir = Vector2.from_angle(randf() * TAU)
		_wander_timer = randf_range(1.5, 3.5)
	var next_pos := global_position + _wander_dir * wander_speed * delta
	# 碰边界：按轴反弹
	if next_pos.x < world_bounds.position.x or next_pos.x > world_bounds.end.x:
		_wander_dir.x = -_wander_dir.x
	if next_pos.y < world_bounds.position.y or next_pos.y > world_bounds.end.y:
		_wander_dir.y = -_wander_dir.y
	_wander_dir = _wander_dir.normalized()
	velocity = _wander_dir * wander_speed


func _state_chase() -> void:
	velocity = global_position.direction_to(_player.global_position) * chase_speed


func _state_attack(delta: float) -> void:
	# 停止移动
	velocity = velocity.move_toward(Vector2.ZERO, chase_speed * delta)
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = fire_rate
		_shoot()


func _shoot() -> void:
	if _bullet_pool == null or _player == null:
		return
	var dir := global_position.direction_to(_player.global_position)
	if dir == Vector2.ZERO:
		return
	var bullet: Bullet = _bullet_pool.acquire()
	bullet.setup(dir, bullet_speed, bullet_damage, &"player", _bullet_pool, 3.0)
	# 出生点前移，避免与自身碰撞体（半径14）重叠导致子弹刚生成就被判定碰撞
	bullet.global_position = global_position + dir * 18.0
	bullet.modulate = Color(1.0, 0.45, 0.45)
