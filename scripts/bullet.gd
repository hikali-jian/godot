## 子弹：直线飞行，命中目标组后造成伤害并回收进对象池。
## 由 AutoTurret / Enemy 通过 ObjectPool.acquire() 取出并 setup()。
class_name Bullet
extends Area2D

var direction: Vector2 = Vector2.ZERO
var speed: float = 0.0
var damage: float = 0.0
## 命中哪个组的节点时结算伤害（玩家子弹为 "enemies"，敌人子弹为 "player"）
var target_group: StringName = &""
## 所属对象池，despawn 时归还
var pool: ObjectPool = null
var life: float = 0.0
## 是否处于飞行状态，防止回收后重复结算
var _active: bool = false


func _ready() -> void:
	# 池里的实例默认不监测碰撞，setup() 时才打开，避免静置时误触发
	set_deferred("monitoring", false)
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


## 发射前配置：方向、速度、伤害、目标组、所属池、存活时间
func setup(dir: Vector2, spd: float, dmg: float, group: StringName, owner_pool: ObjectPool, lifetime: float = 3.0) -> void:
	direction = dir.normalized()
	speed = spd
	damage = dmg
	target_group = group
	pool = owner_pool
	life = lifetime
	_active = true
	monitoring = true
	if direction != Vector2.ZERO:
		rotation = direction.angle()


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	life -= delta
	if life <= 0.0:
		despawn()


func _on_area_entered(area: Area2D) -> void:
	if not _active:
		return
	if area.is_in_group(target_group) and area.has_method("take_damage"):
		area.take_damage(damage)
		despawn()
	# 非目标（如穿过自己飞船）不回收，子弹继续飞行


## 敌人/玩家是 PhysicsBody，命中判定走 body_entered
func _on_body_entered(body: Node2D) -> void:
	if not _active:
		return
	if body.is_in_group(target_group) and body.has_method("take_damage"):
		body.take_damage(damage)
		despawn()
	# 非目标不回收：子弹可能从自己飞船身上穿过继续杀敌


## 回收：归还对象池（池会隐藏并禁用 process），不 queue_free。
## 注意：本函数可能在 area_entered 信号回调内执行，
## monitoring 必须用 set_deferred 修改，否则 Godot 会报错。
func despawn() -> void:
	if not _active:
		return
	_active = false
	set_deferred("monitoring", false)
	if pool != null:
		pool.release(self)
	else:
		hide()
		set_physics_process(false)