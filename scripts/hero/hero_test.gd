extends Node2D
## 영웅 확인용 테스트 씬. 에디터에서 F6으로 실행해 A/D 또는 방향키로 움직인다.
## 화면 없이(--headless) 실행하면 자동 검사 후 종료한다.

var _failures: int = 0

@onready var _battlefield: Battlefield = $Battlefield
@onready var _hero: Hero = $Hero


func _ready() -> void:
	_battlefield.set_camera_target(_hero)
	if DisplayServer.get_name() == "headless":
		await _check_movement()
		await _check_death()
		print("영웅 자동 검사 실패 ", _failures, "개")
		get_tree().quit(1 if _failures > 0 else 0)


func _check_movement() -> void:
	await _wait_physics(30)
	_check(_hero.is_on_floor(), "지면 위에 서 있음")
	_check(_hero.health.current == _hero.data.max_health, "체력이 HeroData 값으로 초기화됨")

	var start_x: float = _hero.global_position.x
	Input.action_press("move_right")
	await _wait_physics(30)
	var moved: float = _hero.global_position.x - start_x
	_check(absf(moved - _hero.data.move_speed * 0.5) < 15.0, "오른쪽으로 move_speed만큼 이동")
	_check(_hero.facing == 1, "오른쪽을 바라봄")

	_hero.global_position.x = _hero.get_max_x() - 10.0
	await _wait_physics(30)
	_check(is_equal_approx(_hero.global_position.x, _hero.get_max_x()), "오른쪽 경계에서 멈춤")
	var original_width: int = _battlefield.width
	_battlefield.width = 2000
	await _wait_physics(2)
	_check(is_equal_approx(_hero.global_position.x, 2000.0 - _hero.edge_margin), "전장 폭이 바뀌면 경계도 바뀜")
	_battlefield.width = original_width
	Input.action_release("move_right")

	_hero.global_position.x = _hero.get_min_x() + 10.0
	Input.action_press("move_left")
	await _wait_physics(30)
	_check(is_equal_approx(_hero.global_position.x, _hero.get_min_x()), "왼쪽 경계에서 멈춤")
	_check(_hero.facing == -1 and _hero.visual.scale.x < 0.0, "왼쪽을 바라봄")
	Input.action_release("move_left")

	await _wait_physics(5)
	var stop_x: float = _hero.global_position.x
	await _wait_physics(10)
	_check(is_equal_approx(_hero.global_position.x, stop_x), "키를 떼면 멈춤")
	_check(_has_key("move_left", KEY_A) and _has_key("move_left", KEY_LEFT), "왼쪽 키: A, ←")
	_check(_has_key("move_right", KEY_D) and _has_key("move_right", KEY_RIGHT), "오른쪽 키: D, →")


func _check_death() -> void:
	_hero.health.take_damage(_hero.health.max_health)
	await _wait_physics(2)
	_check(not _hero.visible and _hero.collision_layer == 0, "죽으면 화면과 감지에서 빠짐")


func _has_key(action: StringName, key: Key) -> bool:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	return InputMap.event_is_action(event, action)


func _wait_physics(frames: int) -> void:
	for i: int in frames:
		await get_tree().physics_frame


func _check(passed: bool, description: String) -> void:
	if passed:
		print("PASS: ", description)
	else:
		_failures += 1
		push_error("FAIL: " + description)
