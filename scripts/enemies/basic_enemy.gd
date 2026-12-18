class_name BasicEnemy
extends CharacterBody2D
## 왼쪽으로 걸어가다 아군(영웅·유닛·건물·기지)이 사거리에 들어오면 멈춰서 공격하는 적.
## 루트 원점은 발끝이다 (지면 윗면에 맞춤).

@export var data: EnemyData

@onready var health: Health = $Health
@onready var visual: Node2D = $Visual
@onready var attacker: AutoAttacker = $AutoAttacker


func _ready() -> void:
	health.died.connect(_on_died)
	health.setup(data.max_health)
	attacker.attacked.connect(_on_attacked)
	attacker.setup(data.attack_damage, data.attack_range, data.attack_interval)


func _physics_process(delta: float) -> void:
	velocity.x = 0.0 if attacker.get_target() != null else -data.move_speed
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


## 공격할 때 몸이 잠깐 밝아진다.
func _on_attacked(_target: Node2D) -> void:
	visual.modulate = Color(2.0, 2.0, 2.0)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.15)


func _on_died() -> void:
	Events.enemy_killed.emit(self, data.xp_reward)
	queue_free()
