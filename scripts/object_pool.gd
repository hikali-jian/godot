## 通用对象池。
## 用法示例（子弹）：
##   var pool := ObjectPool.new(load("res://scenes/bullet.tscn"), 32)
##   var bullet: Bullet = pool.acquire()
##   bullet.setup(dir, speed, damage, &"enemies", pool)
##   ...用完后（命中/超时）bullet 内部调用 pool.release(bullet)
##
## 注意：池节点本身需要在场景树中、且位于原点（实例用局部坐标==世界坐标）。
## 传入 parent 时构造后会自动把池挂到 parent 下。
class_name ObjectPool
extends Node

## 被池化的场景
var scene: PackedScene
## 当前实例总数（预创建 + 扩容）
var capacity: int:
	get:
		return _capacity

var _capacity: int = 0
var _free: Array[Node] = []


func _init(packed_scene: PackedScene, initial_size: int = 10, parent: Node = null) -> void:
	scene = packed_scene
	assert(scene != null, "ObjectPool: packed_scene 不能为空")
	assert(initial_size >= 0, "ObjectPool: initial_size 不能为负")
	if parent != null:
		# 父节点可能正在初始化子节点（在 _ready 里创建池时会这样），
		# 直接 add_child 会失败，故延迟到空闲帧挂载
		parent.add_child.call_deferred(self)
	for _i in initial_size:
		_free.append(_create_instance())
	_capacity = initial_size


## 取一个可用实例；池空时自动扩容（每次扩 50%，至少 1 个）
func acquire() -> Node:
	if _free.is_empty():
		_grow()
	var inst: Node = _free.pop_back()
	inst.show()
	inst.set_process(true)
	inst.set_physics_process(true)
	return inst


## 回收实例：隐藏 + 禁用 process，但不 queue_free
func release(obj: Node) -> void:
	if obj == null or not obj.is_inside_tree():
		return
	obj.hide()
	obj.set_process(false)
	obj.set_physics_process(false)
	if not _free.has(obj):
		_free.append(obj)


## 扩容：总数 +50%
func _grow() -> void:
	var extra: int = maxi(1, int(ceil(float(_capacity) * 0.5)))
	_capacity += extra
	for _i in extra:
		_free.append(_create_instance())


func _create_instance() -> Node:
	var inst: Node = scene.instantiate()
	inst.hide()
	inst.set_process(false)
	inst.set_physics_process(false)
	add_child(inst)
	return inst