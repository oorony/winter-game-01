extends Node2D
## Health 확인용 테스트 씬. 에디터에서 F6으로 실행한다.
## 자동 검사 후, 공격 범위(Area2D)에 들어온 더미가 0.5초마다 피해를 받아 죽는다.

const DUMMY_HEALTH: int = 30
const HIT_DAMAGE: int = 10

var _failures: int = 0
var _target: Health

@onready var _dummy: StaticBody2D = $Dummy
@onready var _hp_label: Label = $Dummy/HpLabel
@onready var _attack_range: Area2D = $AttackRange
@onready var _attack_timer: Timer = $AttackTimer
@onready var _result_label: Label = $ResultLabel


func _ready() -> void:
	_run_checks()
	var health: Health = Health.of(_dummy)
	health.health_changed.connect(_on_dummy_health_changed)
	health.died.connect(_on_dummy_died)
	health.setup(DUMMY_HEALTH)
	_attack_range.body_entered.connect(_on_attack_range_body_entered)
	_attack_timer.timeout.connect(_on_attack_timer_timeout)


func _run_checks() -> void:
	var health: Health = Health.new()
	health.max_health = 50
	add_child(health)
	_check(health.current == 50, "시작 시 current = max_health")

	var deaths: Array[int] = [0]
	var last_change: Array[int] = [0, 0]
	health.died.connect(func() -> void: deaths[0] += 1)
	health.health_changed.connect(func(current: int, max_value: int) -> void:
		last_change[0] = current
		last_change[1] = max_value)

	health.setup(200)
	_check(health.current == 200 and health.max_health == 200, "setup은 max와 current를 함께 설정")
	_check(last_change == [200, 200], "setup은 health_changed를 emit")
	health.take_damage(100)
	_check(health.current == 100 and last_change == [100, 200], "피해 적용과 health_changed")
	health.set_max_health(300)
	_check(health.current == 200 and health.max_health == 300, "최대치가 늘면 그만큼 회복 (200/300)")
	health.set_max_health(150)
	_check(health.current == 150, "최대치가 줄면 current도 제한")
	health.take_damage(50)
	health.heal(999)
	_check(health.current == 150, "회복은 max를 넘지 않음")
	health.take_damage(-10)
	health.heal(-10)
	_check(health.current == 150, "음수 피해·회복은 무시")

	health.take_damage(999)
	health.take_damage(10)
	_check(health.current == 0 and health.is_dead(), "체력은 0 아래로 내려가지 않음")
	_check(deaths[0] == 1, "died는 한 번만 emit")
	health.heal(50)
	health.set_max_health(500)
	_check(health.is_dead(), "죽은 뒤에는 회복·업그레이드로 살아나지 않음")
	_check(is_instance_valid(health) and not health.is_queued_for_deletion(), "Health는 스스로 삭제하지 않음")

	_check(Health.of(_dummy) == $Dummy/Health, "Health.of는 자식 Health를 반환")
	_check(Health.of(_attack_range) == null, "Health가 없으면 null")
	_check(Health.of(null) == null, "null을 넣어도 null")
	health.queue_free()
	_result_label.text = "자동 검사 통과" if _failures == 0 else "자동 검사 실패: %d개" % _failures


func _check(passed: bool, description: String) -> void:
	if passed:
		print("PASS: ", description)
	else:
		_failures += 1
		push_error("FAIL: " + description)


func _on_attack_range_body_entered(body: Node2D) -> void:
	_target = Health.of(body)
	if _target != null:
		_attack_timer.start()


func _on_attack_timer_timeout() -> void:
	_target.take_damage(HIT_DAMAGE)


func _on_dummy_health_changed(current: int, max_value: int) -> void:
	_hp_label.text = "%d / %d" % [current, max_value]
	print("더미 체력: ", _hp_label.text)


func _on_dummy_died() -> void:
	_attack_timer.stop()
	_dummy.queue_free()
	print("더미 사망, 자동 검사 실패 ", _failures, "개")
	if DisplayServer.get_name() == "headless":
		get_tree().quit(1 if _failures > 0 else 0)
