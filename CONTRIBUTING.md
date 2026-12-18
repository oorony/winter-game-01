# 기여 가이드

## 브랜치 이름
`<타입>/<설명>` — 예: `feat/player-move`, `fix/jump-bug`, `docs/readme-update`

## 커밋 메시지
| 접두어 | 용도 |
|---|---|
| `feat:` | 새 기능 |
| `fix:` | 버그 수정 |
| `docs:` | 문서 |
| `chore:` | 설정, 정리 등 기타 |

예: `feat: 플레이어 좌우 이동 추가`

## 작업 흐름
1. **이슈** 만들기 (feature / bug 템플릿)
2. main 최신으로 받고 **브랜치** 생성
3. 작업 → 커밋 → push → **PR** (본문에 `Closes #N`)
4. 상대가 **리뷰 후 승인**
5. **main에 병합** (Squash merge 권장) → 브랜치 삭제

## Claude Code에 자주 하는 요청 (초보자용)
- `이슈 #N 작업 시작` → main 최신화 후 브랜치 만들고 작업 시작
- `커밋하고 PR 올려줘` → 커밋, push, 템플릿에 맞춰 PR 생성
- `main 최신으로 받아줘` → main pull, 필요하면 내 브랜치에 반영
- `PR #N 리뷰해줘` → 변경 사항을 읽고 리뷰 의견 정리
- `에러 확인해줘` → `godot_console --headless --path . --quit` 실행 후 에러 수정
