extends SceneTree
## HUD 테스트.
## 실행: godot_console --headless --path . --script res://tests/test_hud.gd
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

	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var hud = main.get_node("Hud")
	var base = main.get_node("MainBase")
	var gold = hud.get_node("%GoldLabel")
	var hp = hud.get_node("%BaseHpLabel")
	var bar = hud.get_node("%BaseHpBar")
	var wave = hud.get_node("%WaveLabel")
	var timer = hud.get_node("%TimerLabel")
	var button = hud.get_node("%StartWaveButton")
	var result = hud.get_node("%ResultLabel")

	ok(gold.text == "금화 %d" % eco.gold, "시작 금화 표시: %s" % gold.text)
	ok(hp.text == "기지 1000 / 1000" and bar.value == 1000, "기지 체력 초기값: %s" % hp.text)
	ok(wave.text == "웨이브 1 / 5", "웨이브 번호: %s" % wave.text)
	ok(button.visible and timer.visible and timer.text.begins_with("다음 웨이브까지"), "PREP: 시작 버튼·타이머 보임 (%s)" % timer.text)
	ok(not result.visible, "결과 문구 숨김")

	eco.add_gold(25)
	ok(gold.text == "금화 %d" % eco.gold, "금화 변경 반영: %s" % gold.text)
	base.health.take_damage(250)
	ok(hp.text == "기지 750 / 1000" and bar.value == 750, "기지 피해 반영: %s" % hp.text)

	button.pressed.emit()
	ok(gm.state == gm.State.WAVE, "시작 버튼 → GameManager.start_wave()")
	ok(not button.visible and not timer.visible and wave.text.ends_with("진행 중"), "WAVE: 버튼·타이머 숨김, %s" % wave.text)
	ev.all_enemies_defeated.emit()
	ok(wave.text == "웨이브 2 / 5" and button.visible, "다음 준비 시간: %s, 버튼 다시 보임" % wave.text)
	ok(gold.text == "금화 %d" % eco.gold, "웨이브 보상 금화 반영: %s" % gold.text)

	for i in 4:
		gm.start_wave()
		ev.all_enemies_defeated.emit()
	ok(result.visible and result.text == "클리어!", "승리 → '클리어!'")
	gm.start_game()
	ok(not result.visible and wave.text == "웨이브 1 / 5", "다시 시작 → 결과 문구 숨김")
	gm.start_wave()
	base.health.take_damage(99999)
	ok(result.visible and result.text == "패배...", "기지 파괴 → '패배...'")

	print("FAILURES: ", fails)
	main.queue_free()
	await process_frame
	quit(fails)
