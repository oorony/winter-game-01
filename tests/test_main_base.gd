extends SceneTree
## 메인 기지 테스트.
## 실행: godot_console --headless --path . --script res://tests/test_main_base.gd
## --script 테스트에서는 class_name 타입을 쓰지 않는다 (autoload보다 먼저 컴파일되기 때문).

var fails := 0
var destroyed := 0


func ok(c: bool, d: String) -> void:
	if c:
		print("PASS: ", d)
	else:
		fails += 1
		print("FAIL: ", d)


func _initialize() -> void:
	create_timer(30.0).timeout.connect(func() -> void:
		print("TIMEOUT")
		quit(99))
	await process_frame
	var gm = root.get_node("GameManager")
	var ev = root.get_node("Events")
	ev.base_destroyed.connect(func() -> void: destroyed += 1)

	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var base = main.get_node("MainBase")
	var bf = main.get_node("Battlefield")
	var health = base.get_node("Health")
	var bar = base.get_node("HpBar")
	var health_script = load("res://scripts/combat/health.gd")

	ok(base is StaticBody2D, "루트 = StaticBody2D")
	ok(base.global_position == bf.get_base_position(), "전장의 기지 자리로 이동 %s" % [base.global_position])
	ok(base.is_in_group("allies") and base.is_in_group("base") and not base.is_in_group("buildings"), "그룹 allies·base (buildings 아님)")
	ok(base.get_collision_layer_value(2) and base.collision_mask == 0, "레이어 2번(allies), mask 없음")
	ok(health.max_health == base.data.max_health and health.current == base.data.max_health, ".tres 체력 %d이 setup으로 들어감" % base.data.max_health)
	ok(health_script.of(base) == health, "Health.of(기지)로 찾을 수 있음 (적 공격용)")
	ok(bar.max_value == health.max_health and bar.value == health.current, "체력바 초기값 반영")

	health.take_damage(300)
	ok(bar.value == health.max_health - 300, "피해 → 체력바 갱신")
	ok(gm.state == gm.State.PREP, "게임은 PREP로 시작")
	gm.start_wave()
	health.take_damage(99999)
	ok(health.is_dead() and destroyed == 1, "체력 0 → Events.base_destroyed 1번")
	ok(gm.state == gm.State.DEFEAT, "GameManager가 DEFEAT로 전환")
	health.take_damage(10)
	ok(destroyed == 1, "죽은 뒤 추가 피해에도 다시 emit 안 함")

	print("FAILURES: ", fails)
	main.queue_free()
	await process_frame
	quit(fails)
