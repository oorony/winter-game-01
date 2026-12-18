class_name AutoAttacker
extends Area2D
## 사거리 안의 가장 가까운 대상을 일정 간격으로 자동 공격하는 공통 부품.
## 공격하는 개체의 루트에 자식으로 붙이고, 부모의 _ready에서 setup()을 호출한다.
## 누구를 감지할지는 mask(씬에서 설정)와 target_group으로 정한다.

signal attacked(target: Node2D)

@export var target_group: StringName = &"enemies"

var _damage: int = 0
var _interval: float = 1.0
var _cooldown: float = 0.0

@onready var _shape: CollisionShape2D = $CollisionShape2D


func setup(damage: int, attack_range: float, interval: float) -> void:
	_damage = damage
	_interval = interval
	# 씬의 도형은 인스턴스끼리 공유되므로 개체마다 새로 만든다.
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = attack_range
	_shape.shape = circle


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown > 0.0:
		return
	var target: Node2D = get_target()
	if target == null:
		return
	_cooldown = _interval
	Health.of(target).take_damage(_damage)
	attacked.emit(target)


## 공격할 수 있는 가장 가까운 대상. 없으면 null.
func get_target() -> Node2D:
	var nearest: Node2D = null
	var nearest_distance: float = INF
	for body: Node2D in get_overlapping_bodies():
		if not body.is_in_group(target_group):
			continue
		var body_health: Health = Health.of(body)
		if body_health == null or body_health.is_dead():
			continue
		var distance: float = absf(body.global_position.x - global_position.x)
		if distance < nearest_distance:
			nearest = body
			nearest_distance = distance
	return nearest


## 부모가 죽었을 때처럼 공격을 완전히 멈춘다.
func stop() -> void:
	set_physics_process(false)
