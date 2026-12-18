extends Node2D
## 영웅 확인용 테스트 씬. 에디터에서 F6으로 실행해 A/D 또는 방향키로 움직이고,
## 빨간 더미에 다가가면 자동으로 공격하는지 본다.
## 화면 없이(--headless) 실행하면 자동 검사 후 종료한다.

var _failures: int = 0

@onready var _battlefield: Battlefield = $Battlefield
@onready var _hero: Hero = $Hero


func _ready() -> void:
	_battlefield.set_camera_target(_hero)
	if DisplayServer.get_name() == "headless":
		await _check_movement()
		await _check_attack()
		await _check_death()
		print("영웅 자동 검사 실패 ", _failures, "개")
		get_tree().quit(1 if _failures > 0 else 0)
	else:
		_add_dummy(1200.0, 100, 4, &"enemies")
		_add_dummy(1500.0, 100, 4, &"enemies")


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


func _check_attack() -> void:
	var data: HeroData = _hero.data
	_hero.global_position.x = 1200.0
	var near: Health = _add_dummy(1260.0, 1000, 4, &"enemies")
	var far: Health = _add_dummy(1100.0, 1000, 4, &"enemies")
	var outside: Health = _add_dummy(1200.0 + data.attack_range + 100.0, 1000, 4, &"enemies")
	var ally: Health = _add_dummy(1210.0, 1000, 2, &"allies")
	var hits: Array[int] = [0]
	_hero.attacker.attacked.connect(func(_target: Node2D) -> void: hits[0] += 1)

	await _wait_physics(roundi(data.attack_interval * 60.0 * 3.5))
	_check(hits[0] == 4, "attack_interval마다 공격 (3.5주기 동안 4번, 실제 %d번)" % hits[0])
	_check(near.current == 1000 - data.attack_damage * hits[0], "가장 가까운 적에게 attack_damage만큼 피해")
	_check(far.current == 1000, "더 먼 적은 공격하지 않음")
	_check(outside.current == 1000, "사거리 밖의 적은 공격하지 않음")
	_check(ally.current == 1000, "아군은 공격하지 않음")

	near.take_damage(1000)
	await _wait_physics(roundi(data.attack_interval * 60.0) + 5)
	_check(far.current < 1000, "가까운 적이 죽으면 다음 적을 공격")

	_hero.health.take_damage(_hero.health.max_health)
	var hits_at_death: int = hits[0]
	await _wait_physics(roundi(data.attack_interval * 60.0) + 5)
	_check(hits[0] == hits_at_death, "죽으면 공격하지 않음")


## 발끝이 지면에 닿는 네모 더미를 추가하고 그 Health를 반환한다.
func _add_dummy(x: float, hp: int, layer_bits: int, group: StringName) -> Health:
	var dummy: StaticBody2D = StaticBody2D.new()
	dummy.position = Vector2(x, _battlefield.get_base_position().y)
	dummy.collision_layer = layer_bits
	dummy.collision_mask = 0
	dummy.add_to_group(group)
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = Vector2(40, 80)
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = rectangle
	shape.position.y = -40.0
	dummy.add_child(shape)
	var rect: ColorRect = ColorRect.new()
	rect.size = rectangle.size
	rect.position = Vector2(-20, -80)
	rect.color = Color(0.85, 0.3, 0.3)
	dummy.add_child(rect)
	var health: Health = Health.new()
	health.name = "Health"
	dummy.add_child(health)
	add_child(dummy)
	health.setup(hp)
	health.died.connect(dummy.queue_free)
	return health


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
