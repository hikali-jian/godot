## HUD：从 "player" 组拿到 PlayerShip 引用的 PlayerStats 资源，
## 把血量映射到 TextureProgressBar/ProgressBar 上，监听 hp_changed 实时刷新。
class_name HUD
extends CanvasLayer

@onready var health_bar: ProgressBar = $HealthBar

var _stats: PlayerStats = null


func _ready() -> void:
	# 延迟一帧，确保 PlayerShip 已加入 "player" 组
	call_deferred("_setup")


func _setup() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		push_warning("HUD: 场景中找不到 player")
		return
	_stats = player.get("stats") as PlayerStats
	if _stats == null:
		push_warning("HUD: 玩家的 stats 资源为空")
		return
	_stats.hp_changed.connect(_on_hp_changed)
	_refresh()


func _refresh() -> void:
	health_bar.max_value = float(_stats.max_hp)
	health_bar.value = float(_stats.hp)


func _on_hp_changed(current: int, maximum: int) -> void:
	health_bar.max_value = float(maximum)
	health_bar.value = float(current)
