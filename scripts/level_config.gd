## 关卡配置单例（autoload 名：LevelConfig，已在 project.godot 注册）。
## 从外部 JSON 文件读取关卡参数，改文件即可调整难度，不用动代码：
##   res://resources/levels/level_config.json
## 内容包括：倒计时、刷波间隔、每波敌人数量、出生范围、敌人血量/速度等。
## 字段说明见 docs/关卡配置说明.md。
extends Node

## 配置文件路径（res:// 相对路径）
const CONFIG_PATH := "res://resources/levels/level_config.json"

## 所有关卡（每个元素是一关的配置 Dictionary）
var levels: Array[Dictionary] = []
## 当前启用关卡在 levels 中的下标
var current_level_index: int = 0


func _ready() -> void:
	reload()


## 重新加载配置文件（运行中改完 JSON 后也可手动调用生效）
func reload() -> void:
	levels.clear()
	current_level_index = 0
	if not FileAccess.file_exists(CONFIG_PATH):
		push_warning("LevelConfig: 未找到配置文件 %s，将使用代码内默认值" % CONFIG_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	if not (parsed is Dictionary):
		push_error("LevelConfig: %s 不是合法 JSON（或顶层不是对象）" % CONFIG_PATH)
		return
	var data: Dictionary = parsed
	var raw: Variant = data.get("levels", [])
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				levels.append(item as Dictionary)
	if levels.is_empty():
		push_error("LevelConfig: %s 里没有 levels 关卡数据" % CONFIG_PATH)
		return
	# current_level 是关卡 id（从 1 开始），找到对应关卡；找不到则用第一关
	var want_id: int = int(data.get("current_level", 1))
	for i in levels.size():
		if int(levels[i].get("id", 0)) == want_id:
			current_level_index = i
			return
	push_warning("LevelConfig: 未找到 id=%d 的关卡，使用第一关" % want_id)


## 当前关卡配置；无配置时返回空 Dictionary
func current_level() -> Dictionary:
	if current_level_index < 0 or current_level_index >= levels.size():
		return {}
	return levels[current_level_index]


## 敌人子配置；未配置时返回空 Dictionary
func enemy_config() -> Dictionary:
	var ec: Variant = current_level().get("enemy", {})
	if ec is Dictionary:
		return ec
	return {}


## 总倒计时（秒）
func total_time() -> float:
	return float(current_level().get("total_time", 60.0))


## 剩余多少秒开始显示顶部提示
func warn_time() -> float:
	return float(current_level().get("warn_time", 15.0))


## 刷波间隔（秒）
func wave_interval() -> float:
	return float(current_level().get("wave_interval", 10.0))


## 每波敌人数量
func enemies_per_wave() -> int:
	return int(current_level().get("enemies_per_wave", 20))


## 随机出生范围；未配置时返回 fallback
func spawn_area(fallback: Rect2) -> Rect2:
	var sa: Variant = current_level().get("spawn_area", {})
	if not (sa is Dictionary) or (sa as Dictionary).is_empty():
		return fallback
	var d: Dictionary = sa
	return Rect2(
		float(d.get("x", fallback.position.x)),
		float(d.get("y", fallback.position.y)),
		float(d.get("width", fallback.size.x)),
		float(d.get("height", fallback.size.y)))


## 敌人场景路径覆盖（以后每关用不同敌人时用）；未配置返回空串
func enemy_scene_path() -> String:
	return str(enemy_config().get("scene", ""))