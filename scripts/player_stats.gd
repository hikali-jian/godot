## 玩家属性资源：用 Resource 封装 hp / 等级 / 攻击力等数值。
## 在检查器里以 @export 引用挂到 PlayerShip 上，HUD 血量条监听 hp_changed 信号。
class_name PlayerStats
extends Resource

## 血量变化信号（current, maximum），HUD 据此刷新血条
signal hp_changed(current: int, maximum: int)

@export var max_hp: int = 100:
	set(value):
		max_hp = maxi(1, value)
		hp_changed.emit(hp, max_hp)

@export var hp: int = 100:
	set(value):
		var old := hp
		hp = clampi(value, 0, max_hp)
		if hp != old:
			hp_changed.emit(hp, max_hp)

@export var level: int = 1
@export var attack: float = 10.0

##  convenience：治疗并夹紧到 [0, max_hp]
func heal(amount: int) -> void:
	hp += amount

##  convenience：受伤
func damage(amount: int) -> void:
	hp -= amount