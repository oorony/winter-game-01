class_name GameConfig
extends Resource
## 게임 전체 설정값. data/game_config.tres에 값을 넣는다.
## 숫자를 코드에 직접 쓰지 않기 위한 곳 (docs/architecture.md 8번).

## 클리어에 필요한 웨이브 수
@export var total_waves: int = 5
## 웨이브 사이 준비 시간(초)
@export var prep_time: float = 20.0
## 게임 시작 시 금화
@export var starting_gold: int = 100
## 웨이브를 막을 때마다 받는 기본 금화
@export var wave_clear_gold: int = 50
