extends SceneTree
## GameManager 상태 전환 테스트.
## 실행: godot_console --headless --path . --script res://tests/test_game_manager.gd
## 통과하면 종료 코드 0, 실패 개수만큼 종료 코드가 올라간다.

var events_log: Array = []
var fails := 0
func ok(c: bool, d: String) -> void:
	if c: print("PASS: ", d)
	else: fails += 1; print("FAIL: ", d, "  events_log=", events_log)
func _initialize() -> void:
	await process_frame
	var gm = root.get_node("GameManager"); var ev = root.get_node("Events")
	var S = gm.State
	ev.game_state_changed.connect(func(s): events_log.append("state:%d" % s))
	ev.prep_started.connect(func(n): events_log.append("prep:%d" % n))
	ev.wave_started.connect(func(n): events_log.append("wave:%d" % n))
	ev.wave_cleared.connect(func(n): events_log.append("cleared:%d" % n))
	ev.game_over.connect(func(v): events_log.append("over:%s" % v))
	ok(gm.state == S.MENU, "처음 상태는 MENU")
	gm.start_game()
	ok(gm.state == S.PREP and gm.wave_number == 1 and events_log.has("prep:1"), "start_game → PREP, prep_started(1)")
	ok(is_equal_approx(gm.prep_time_left, gm.CONFIG.prep_time), "준비 시간 = CONFIG.prep_time (preload 상수 동작)")
	gm.start_wave()
	ok(gm.state == S.WAVE and events_log.has("wave:1"), "start_wave → WAVE, wave_started(1)")
	events_log.clear(); gm.start_wave()
	ok(events_log.is_empty(), "WAVE 중 start_wave는 무시")
	ev.all_enemies_defeated.emit()
	ok(events_log == ["cleared:1", "state:%d" % S.PREP, "prep:2"] and gm.wave_number == 2, "적 전멸 → wave_cleared(1) → PREP, prep_started(2)")
	events_log.clear(); ev.all_enemies_defeated.emit()
	ok(events_log.is_empty() and gm.state == S.PREP, "PREP 중 all_enemies_defeated는 무시")
	for i in 4:
		gm.start_wave(); ev.all_enemies_defeated.emit()
	ok(gm.state == S.VICTORY and events_log.count("over:true") == 1 and events_log.has("cleared:5"), "5웨이브 → VICTORY, game_over(true) 1번")
	ok(not events_log.has("prep:6"), "마지막 웨이브 뒤 준비 시간 없음")
	ev.base_destroyed.emit(); ev.all_enemies_defeated.emit()
	ok(gm.state == S.VICTORY and events_log.count("over:true") == 1 and events_log.count("over:false") == 0, "승리 뒤 기지 파괴·적 전멸 무시 (최종 상태)")
	events_log.clear(); gm.start_game()
	ok(gm.state == S.PREP and gm.wave_number == 1 and events_log == ["state:%d" % S.MENU, "state:%d" % S.PREP, "prep:1"], "다시 start_game → reset 후 1웨이브 PREP")
	gm.prep_time_left = 0.05
	for i in 20: await process_frame
	ok(gm.state == S.WAVE and events_log.has("wave:1"), "준비 시간이 0이 되면 자동 웨이브 시작")
	events_log.clear(); ev.base_destroyed.emit()
	ok(gm.state == S.DEFEAT and events_log.count("over:false") == 1, "WAVE 중 기지 파괴 → DEFEAT, game_over(false)")
	ev.all_enemies_defeated.emit(); ev.base_destroyed.emit()
	ok(not events_log.has("cleared:1") and events_log.count("over:false") == 1, "패배 뒤 시그널 무시, game_over 1번")
	gm.start_game(); gm.start_wave(); events_log.clear()
	var k := InputEventKey.new(); k.keycode = KEY_F9; k.pressed = true
	root.push_input(k)
	ok(events_log.has("cleared:1"), "디버그 F9 → 적 전멸 처리")
	gm.reset()
	gm.prep_time_left = 0.0
	for i in 5: await process_frame
	ok(gm.state == S.MENU, "MENU에서는 타이머가 흐르지 않음")
	# main.tscn 실행 시 자동 시작
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	ok(gm.state == S.PREP and gm.wave_number == 1, "main.tscn 로드 → main.gd가 start_game 호출")
	print("FAILURES: ", fails)
	quit(fails)
