extends Node2D
## 기본 적 확인용 테스트 씬. 에디터에서 F6으로 실행하면 적이 걸어와 파란 네모와 영웅을 공격한다.
## 화면 없이(--headless) 실행하면 자동 검사 후 종료한다.

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/basic_enemy.tscn")

var _failures: int = 0
var _killed: Array[Node2D] = []
var _last_xp: int = 0

@onready var _battlefield: Battlefield = $Battlefield
@onready var _hero: Hero = $Hero
@onready var _wall: StaticBody2D = $Wall


func _ready() -> void:
	Events.enemy_killed.connect(_on_enemy_killed)
	_battlefield.set_camera_target(_hero)
	if DisplayServer.get_name() == "headless":
		await _run_checks()
		print("적 자동 검사 실패 ", _failures, "개")
		get_tree().quit(1 if _failures > 0 else 0)
	else:
		for x: float in [1100.0, 1200.0, 1300.0]:
			_spawn(x)


func _run_checks() -> void:
	var wall_health: Health = Health.of(_wall)
	var enemy: BasicEnemy = _spawn(1300.0)
	var other: BasicEnemy = _spawn(1800.0)
	var data: EnemyData = enemy.data
	await _wait_physics(30)
	_check(enemy.is_on_floor(), "지면 위를 걸음")
	_check(enemy.health.current == data.max_health, "체력이 EnemyData 값으로 초기화됨")
	_check(absf(1300.0 - enemy.global_position.x - data.move_speed * 0.5) < 5.0, "왼쪽으로 move_speed만큼 이동")

	enemy.global_position.x = _wall.global_position.x + data.attack_range + 40.0
	wall_health.setup(data.attack_damage * 2)
	await _wait_physics(40)
	var stop_x: float = enemy.global_position.x
	await _wait_physics(10)
	_check(is_equal_approx(enemy.global_position.x, stop_x), "아군이 사거리에 들어오면 멈춤")
	_check(stop_x > _wall.global_position.x, "아군을 지나치지 않음")
	_check(wall_health.current == data.attack_damage, "attack_damage만큼 공격")
	_check(other.health.current == data.max_health and enemy.health.current == data.max_health, "적끼리는 공격하지 않음")

	await _wait_physics(roundi(data.attack_interval * 60.0) + 10)
	_check(wall_health.is_dead(), "attack_interval마다 다시 공격")
	_check(enemy.global_position.x < stop_x, "대상이 죽으면 다시 전진")

	_hero.global_position.x = other.global_position.x - 100.0
	await _wait_physics(60)
	_check(_hero.health.current < _hero.data.max_health, "영웅도 같은 방식으로 공격")

	enemy.health.take_damage(999)
	enemy.health.take_damage(999)
	_check(_killed.count(enemy) == 1 and _last_xp == data.xp_reward, "죽으면 enemy_killed를 한 번, xp_reward와 함께 emit")
	await _wait_physics(2)
	_check(not is_instance_valid(enemy), "죽으면 삭제됨")


func _spawn(x: float) -> BasicEnemy:
	var enemy: BasicEnemy = ENEMY_SCENE.instantiate()
	enemy.position = Vector2(x, _battlefield.get_enemy_spawn_position().y)
	add_child(enemy)
	return enemy


func _on_enemy_killed(enemy: Node2D, xp_reward: int) -> void:
	_killed.append(enemy)
	_last_xp = xp_reward


func _wait_physics(frames: int) -> void:
	for i: int in frames:
		await get_tree().physics_frame


func _check(passed: bool, description: String) -> void:
	if passed:
		print("PASS: ", description)
	else:
		_failures += 1
		push_error("FAIL: " + description)
