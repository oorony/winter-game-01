extends SceneTree
## Economy(금화) 테스트.
## 실행: godot_console --headless --path . --script res://tests/test_economy.gd
## 통과하면 종료 코드 0, 실패 개수만큼 종료 코드가 올라간다.

var gold_log: Array = []
var fails := 0


func ok(c: bool, d: String) -> void:
	if c:
		print("PASS: ", d)
	else:
		fails += 1
		print("FAIL: ", d, "  gold_log=", gold_log)


func _initialize() -> void:
	await process_frame
	var eco = root.get_node("Economy")
	var gm = root.get_node("GameManager")
	var ev = root.get_node("Events")
	var cfg = eco.CONFIG
	ev.gold_changed.connect(func(g: int) -> void: gold_log.append(g))

	ok(eco.gold == cfg.starting_gold, "시작 금화 = CONFIG.starting_gold (%d)" % cfg.starting_gold)
	eco.add_gold(30)
	ok(eco.gold == cfg.starting_gold + 30 and gold_log.back() == eco.gold, "add_gold → 증가 + gold_changed")
	gold_log.clear()
	eco.add_gold(0)
	eco.add_gold(-50)
	ok(eco.gold == cfg.starting_gold + 30 and gold_log.is_empty(), "0·음수 add_gold는 무시, 시그널 없음")
	ok(eco.spend_gold(30) and eco.gold == cfg.starting_gold, "spend_gold 성공 → true, 차감")
	gold_log.clear()
	ok(not eco.spend_gold(cfg.starting_gold + 1) and eco.gold == cfg.starting_gold and gold_log.is_empty(), "부족하면 false, 차감·시그널 없음")
	ok(not eco.spend_gold(-10) and eco.gold == cfg.starting_gold, "음수 spend_gold는 false")
	ok(eco.can_afford_gold(cfg.starting_gold) and not eco.can_afford_gold(cfg.starting_gold + 1), "can_afford_gold 경계값")
	ok(eco.spend_gold(cfg.starting_gold) and eco.gold == 0, "전부 쓰면 0")

	gold_log.clear()
	gm.start_game()
	ok(eco.gold == cfg.starting_gold and gold_log == [cfg.starting_gold], "start_game → Economy.reset, gold_changed(시작 금화)")
	gm.start_wave()
	ev.all_enemies_defeated.emit()
	ok(eco.gold == cfg.starting_gold + cfg.wave_clear_gold, "웨이브 클리어 → +%d" % cfg.wave_clear_gold)
	ev.all_enemies_defeated.emit()
	ok(eco.gold == cfg.starting_gold + cfg.wave_clear_gold, "PREP 중 늦은 시그널로 보상이 두 번 들어오지 않음")

	gm.start_game()
	ok(eco.gold == cfg.starting_gold, "다시하기(start_game) → 금화 초기화")

	print("FAILURES: ", fails)
	quit(fails)
