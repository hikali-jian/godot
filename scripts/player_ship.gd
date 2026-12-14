## 玩家飞船：RigidBody2D 惯性移动。
## - WASD / 左摇杆（move_* 动作）施加推力，方向即输入方向
## - 松键后靠 linear_damp 缓慢滑行（惯性感），不立即停止
## - 空格触发 AutoTurret.fire_manual() 朝机头方向发射
## 手感参数建议（质量=1）：
##   thrust_force 1000、linear_damp 1.5、max_speed 450
class_name PlayerShip
extends RigidBody2D

## 角色属性资源（hp/等级/攻击力），在检查器中引用 player_stats.tres
@export var stats: PlayerStats

@export_group("手感参数")
## 推力（牛顿，质量=1 时 1 力 = 1 px/s² 加速度）
@export var thrust_force: float = 1000.0
## 线性阻尼：决定松键后的滑行长度。1.0~2.0 之间调
@export var linear_damp_value: float = 1.5
## 速度上限，防止无限加速
@export var max_speed: float = 450.0
## 机头朝向平滑速度（视觉转向，不影响物理）
@export var turn_lerp_speed: float = 12.0

@onready var ship_visual: Node2D = $ShipVisual
@onready var turret: AutoTurret = $AutoTurret

## 机头朝向（弧度）
var facing: float = 90.0
var _is_dead: bool = false


func _ready() -> void:
	add_to_group("player")
	gravity_scale = 0.0
	linear_damp = linear_damp_value
	if stats == null:
		stats = PlayerStats.new()


func _physics_process(delta: float) -> void:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir != Vector2.ZERO:
		# 朝输入方向施加推力（作用在质心，不产生扭矩）
		apply_central_force(input_dir * thrust_force)
		facing = input_dir.angle()
	# 限速，保持可控
	if linear_velocity.length() > max_speed:
		linear_velocity = linear_velocity.normalized() * max_speed
	# 机身视觉快速转向输入方向（lerp 转向手感 crisp，不用物理扭矩）
	ship_visual.rotation = lerp_angle(ship_visual.rotation, facing, clampf(turn_lerp_speed * delta, 0.0, 1.0))


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("fire") and not _is_dead:
		turret.fire_manual()


## 被子弹命中时调用（Bullet 通过 take_damage 结算）
func take_damage(amount: float) -> void:
	if stats == null or _is_dead:
		return
	stats.damage(int(round(amount)))
	if stats.hp <= 0:
		_die()


func _die() -> void:
	_is_dead = true
	# 演示用：1.2 秒后满血重生回原点
	await get_tree().create_timer(1.2).timeout
	stats.hp = stats.max_hp
	linear_velocity = Vector2.ZERO
	global_position = Vector2.ZERO
	_is_dead = false
