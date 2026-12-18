class_name Hero
extends CharacterBody2D
## 플레이어가 좌우로 움직이는 영웅. 루트 원점은 발끝이다 (지면 윗면에 맞춤).

@export var data: HeroData
## 원점이 벗어날 수 없는 전장 좌우 경계.
@export var min_x: float = 20.0
@export var max_x: float = 2540.0

## 바라보는 방향. 1 = 오른쪽, -1 = 왼쪽.
var facing: int = 1

@onready var health: Health = $Health
@onready var visual: Node2D = $Visual


func _ready() -> void:
	health.died.connect(_on_died)
	health.setup(data.max_health)


func _physics_process(delta: float) -> void:
	var direction: float = Input.get_axis("move_left", "move_right")
	velocity.x = direction * data.move_speed
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
	global_position.x = clampf(global_position.x, min_x, max_x)
	if not is_zero_approx(direction):
		_face(1 if direction > 0.0 else -1)


func _face(new_facing: int) -> void:
	facing = new_facing
	visual.scale.x = facing


## 부활 규칙은 미정이라, 우선 화면과 적의 감지에서 빠지고 멈추기만 한다.
func _on_died() -> void:
	set_physics_process(false)
	set_deferred("collision_layer", 0)
	hide()
