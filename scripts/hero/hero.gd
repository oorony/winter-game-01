class_name Hero
extends CharacterBody2D
## 플레이어가 좌우로 움직이고, 공격은 자동으로 하는 영웅. 루트 원점은 발끝이다 (지면 윗면에 맞춤).

@export var data: HeroData
## 이동 범위를 정하는 전장. 폭(width)이 바뀌면 경계도 따라 바뀐다.
@export var battlefield: Battlefield
## 전장 양 끝에서 원점이 떨어져 있어야 하는 거리 (px). 몸 폭의 절반.
@export var edge_margin: float = 20.0

## 바라보는 방향. 1 = 오른쪽, -1 = 왼쪽.
var facing: int = 1

@onready var health: Health = $Health
@onready var visual: Node2D = $Visual
@onready var attacker: AutoAttacker = $AutoAttacker


func _ready() -> void:
	health.died.connect(_on_died)
	health.setup(data.max_health)
	attacker.attacked.connect(_on_attacked)
	attacker.setup(data.attack_damage, data.attack_range, data.attack_interval)


func _physics_process(delta: float) -> void:
	var direction: float = Input.get_axis("move_left", "move_right")
	velocity.x = direction * data.move_speed
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	global_position.x = clampf(global_position.x, get_min_x(), get_max_x())
	if not is_zero_approx(direction):
		_face(1 if direction > 0.0 else -1)


func get_min_x() -> float:
	return battlefield.global_position.x + edge_margin


func get_max_x() -> float:
	return battlefield.global_position.x + battlefield.width - edge_margin


func _face(new_facing: int) -> void:
	facing = new_facing
	visual.scale.x = facing


## 공격할 때 몸이 잠깐 밝아진다.
func _on_attacked(_target: Node2D) -> void:
	visual.modulate = Color(2.0, 2.0, 2.0)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.15)


## 부활 규칙은 미정이라, 우선 화면과 적의 감지에서 빠지고 멈추기만 한다.
func _on_died() -> void:
	set_physics_process(false)
	attacker.stop()
	set_deferred("collision_layer", 0)
	hide()
