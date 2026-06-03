# Mini Mecha Survivors

Godot 4.x로 만든 탑다운 메카 자동 슈터 프로토타입입니다. 60초 동안 몰려오는 적을 버티고, 전투 데이터(XP)를 모아 레벨업할 때마다 3개의 모듈 중 하나를 선택하며 코어 궁극기를 충전하는 구조입니다.

## 실행

Godot 4에서 이 폴더를 프로젝트로 열고 `scenes/Main.tscn`을 실행하세요.

## 테스트

현재 workspace의 Godot 실행 파일 기준:

```bash
/home/user/gametest/Godot_v4.6.3-stable_mono_linux_x86_64/Godot_v4.6.3-stable_mono_linux.x86_64 --headless --path /home/user/gametest/mecha_survivor_godot --script res://tests/SmokeTest.gd
```

## 조작

- 이동: 방향키 또는 WASD
- 부스트: Space
- 코어 궁극기: Shift 또는 마우스 가운데 버튼
- 업그레이드 선택: 숫자 1, 2, 3
- 결과 화면 재시작: R

## 게임 목표

60초 동안 버티면 승리합니다. 자동 가우스 사격과 근접 방어 펄스가 적을 공격하고, 적을 처치하면 전투 데이터와 코어 게이지가 충전됩니다. 동기화 레벨이 오르면 모듈 3개 중 하나를 선택하고, 코어가 준비되면 궁극기로 주변 적을 끌어당기며 큰 피해를 줄 수 있습니다.

## 현재 구성

- 플레이어: XF01 메카 스프라이트 프레임 기반 렌더링
- 적 타입: 스카우트, 어설트, 탱크
- 성장: XP 기반 레벨업과 3지선다 모듈 선택
- HUD: 한국어 상태 표시, 자동 조준 readout, 레벨/XP 바, 업그레이드 패널
- 테스트: 로딩, 입력, 풀 생성, 적 타입, XP 보상, 레벨업, 업그레이드, 궁극기, 재시작 검증

## 추가 에셋

- Kenney UI Audio: `res://addons/kenney_ui_audio/` (CC0)
- Kenney Particle Pack: `res://addons/kenney_particle_pack/` (CC0)
- XF01 메카 스프라이트: `res://assets/mecha_unit_xf01/player/`

Kenney 오디오는 임시 메카 효과음으로, 파티클 스프라이트는 총구 화염, 스파크, 연기, 코어 펄스 효과로 사용합니다.
