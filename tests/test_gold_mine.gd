extends SceneTree
## 금화 건물(금광) 테스트.
## 실행: godot_console --headless --path . --script res://tests/test_gold_mine.gd
## --script 테스트에서는 class_name 타입을 쓰지 않는다 (autoload보다 먼저 컴파일되기 때문).

var fails := 0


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
	var eco = root.get_node("Economy")
	var ev = root.get_node("Events")
	var cfg = gm.CONFIG

	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var slots = main.get_node("BuildSlots")
	var names: Array = slots.options.map(func(o): return o.display_name)
	ok(names == ["방어탑", "금광"], "건설 메뉴 = %s" % [names])
	var mine_data = slots.options[1]
	var list: Array = slots.get_slots()

	eco.add_gold(500)
	ok(list[0].build(mine_data) and list[1].build(mine_data), "후방 2칸에 금광 건설")
	var mine = list[0].building
	var mine2 = list[1].building
	ok(mine.get_node("Health").current == mine_data.max_health, "금광 체력 = .tres %d" % mine_data.max_health)
	ok(mine.is_in_group("buildings") and mine.get_collision_layer_value(2), "금광 = 그룹 buildings, 레이어 2번")
	ok(mine.get_gold() == 20, "Lv.1 생산량 20")

	var before: int = eco.gold
	gm.start_wave()
	ev.all_enemies_defeated.emit()
	var expected: int = before + cfg.wave_clear_gold + 20 + 20
	ok(eco.gold == expected, "웨이브 클리어 → 기본 %d + 금광 20 × 2 = %d (실제 %d)" % [cfg.wave_clear_gold, expected, eco.gold])
	ok(mine.get_node("GoldPopup").visible and mine.get_node("GoldPopup").text == "+20", "'+20' 표시")

	ok(list[0].upgrade() and mine.get_gold() == 35, "업그레이드 Lv.2 → 생산량 35")
	before = eco.gold
	gm.start_wave()
	ev.all_enemies_defeated.emit()
	ok(eco.gold == before + cfg.wave_clear_gold + 35 + 20, "Lv.2 금광 35 + Lv.1 금광 20 지급")

	# 준비 시간에 늦게 온 시그널 → wave_cleared가 안 나가므로 지급 없음
	before = eco.gold
	ev.all_enemies_defeated.emit()
	ok(eco.gold == before, "PREP 중 늦은 시그널로 금광 지급 없음")

	# 파괴된 금광은 더 이상 지급 안 함
	mine2.get_node("Health").take_damage(99999)
	await process_frame
	await process_frame
	ok(list[1].building == null, "금광 파괴 → 빈 자리")
	before = eco.gold
	gm.start_wave()
	ev.all_enemies_defeated.emit()
	ok(eco.gold == before + cfg.wave_clear_gold + 35, "파괴된 금광은 지급 안 함 (남은 금광 35만)")

	print("FAILURES: ", fails)
	main.queue_free()
	await process_frame
	quit(fails)
