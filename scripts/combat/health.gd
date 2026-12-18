class_name Health
extends Node
## 기지·건물·영웅·적·유닛이 함께 쓰는 체력 컴포넌트.
## 씬 루트(물리 몸체)의 자식으로, 노드 이름을 반드시 "Health"로 붙인다.
## 죽음 처리(삭제, 시그널 방송 등)는 부모가 died를 connect해서 한다.

signal health_changed(current: int, max_value: int)
signal died

@export var max_health: int = 100

var current: int


func _ready() -> void:
	current = max_health


## 최대 체력과 현재 체력을 함께 설정한다. 부모의 _ready에서 .tres 값으로 호출한다.
func setup(max_value: int) -> void:
	max_health = maxi(max_value, 1)
	current = max_health
	health_changed.emit(current, max_health)


## 업그레이드용. 늘어난 만큼 현재 체력도 회복하고, 줄면 새 최대치에 맞춘다.
func set_max_health(new_max: int) -> void:
	new_max = maxi(new_max, 1)
	if not is_dead():
		current = mini(current + maxi(new_max - max_health, 0), new_max)
	max_health = new_max
	health_changed.emit(current, max_health)


func take_damage(amount: int) -> void:
	if amount <= 0 or is_dead():
		return
	current = maxi(current - amount, 0)
	health_changed.emit(current, max_health)
	if is_dead():
		died.emit()


## 이미 죽은 개체는 회복하지 않는다.
func heal(amount: int) -> void:
	if amount <= 0 or is_dead():
		return
	current = mini(current + amount, max_health)
	health_changed.emit(current, max_health)


func is_dead() -> bool:
	return current <= 0


## node의 자식 "Health"를 찾아 반환한다. 없으면 null.
static func of(node: Node) -> Health:
	if node == null:
		return null
	return node.get_node_or_null("Health") as Health
