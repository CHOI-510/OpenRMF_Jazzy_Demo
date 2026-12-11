# 재개 지점

## 현재 범위

Jazzy 바이너리와 공식 2.3.0 호스트 Office 헤드리스에서 Patrol과 Delivery 완료를 확인했다. 독립 프로젝트에 Git SHA pin, 에셋 manifest 및 설치·실행·검증 도구가 있다. 구체적인 운영 및 시각화 상태는 [VALIDATION.md](VALIDATION.md)를 확인한다.

2026-12-11 배포 감사에서 domain/RMW/partition 예시를 142/Cyclone/142로 정렬하고 저장소 정적 테스트 전체가 통과했다. 아직 Git remote는 없고 변경 파일은 commit 전이다. 안정판 release 대신 `v0.1.0-alpha.1` 후보로 최초 공개하는 것이 적절하다. 142 Web 통합, 대화형 Dashboard 로그인/UI task, clean ROS node shutdown, 실제 새 PC 설치는 미검증 또는 부분 검증이다.

## 다음 독립 검증

1. `http://localhost:3000`에서 사용자가 Dashboard 지도와 두 로봇 marker를 보고 UI로 Patrol 및 Delivery를 각각 제출한다. Dashboard에 표시된 task ID를 API state와 Fleet 위치 이동/완료에 대조해 `VALIDATION.md`에 기록한다. REST API 지도·Fleet·Patrol·Delivery와 별도 workspace headless 검증은 통과했으며 UI 버튼 검증은 아직 아니다.
2. 프로젝트 실행 및 신규 Web 서비스 기본 ROS domain은 142다. 이미 실행 중인 기존 Web/API 컨테이너는 domain 68이므로 사용자가 교체를 요청하기 전에는 중지하지 않는다. 142 Web 연동 시험은 승인된 시점에 `RMF_ROS_DOMAIN_ID=142 ./scripts/rmf_web.sh down` 후 같은 환경값으로 `up`해 수행한다.
3. 별도 Ubuntu 24.04/Jazzy 컴퓨터에서 APT, rosdep, pin, 18개 모델 다운로드, 빌드, headless 작업과 GUI/Web 결과를 같은 표에 추가한다.
4. Clinic과 Hotel에서 다층 그래프, 복수 fleet과 lift 검증부터 확장한다. 해당 데모 실행에 필요한 모델만 추가한다.
5. 이번에 추가한 `--gpu auto|intel|nvidia` 옵션은 NVIDIA preflight, 통합 Office GUI, RViz standalone과 repository 테스트에서 확인했다. UI 조작 응답성과 Force Quit 재현은 미검증이다. Gazebo GUI-only attach도 서버 접근 오류로 완료하지 못했다. 재시험 시 먼저 호스트 server `/clock` 상태를 확인한다. [성능 문서](PERFORMANCE.md) 참고.
6. 다른 PC의 완전한 새 Ubuntu 24.04/Jazzy 설치를 검증한다. 특히 Fuel egress, Docker/GHCR 접근, Cyclone DDS, APT package versions, 포트 충돌과 NVIDIA 없는 `--gpu auto` 흐름을 기록한다. 현재 APT package snapshot 및 Fuel model revision은 고정하지 않았다.
7. GitHub 원격은 현재 설정하지 않았고 push하지 않았다. 최종 파일 점검 후 사용자가 승인하면 원격 저장소 및 push 절차를 진행한다.

## 팀 프로젝트 재사용

협동3에서는 지도와 fleet 구성을 교체하고 Easy Full Control, ROS 2 Robot API, Mock Backend, RTX 5080의 Isaac Sim Backend 순서로 연동한다. Navigate/Stop/PerformAction과 Pick·Place의 결과, DDS 시각·namespace·TF, 공유 구역, 실패 복구를 별도로 검증한다. 협동4에서는 현장 SLAM 지도와 Nav2 navigation backend를 연결하고 localization 및 로봇 상태를 검증한다. 두 프로젝트에 공통으로 남는 ROS 2–RMF bridge 인터페이스는 구현과 검증 범위가 일치할 때 별도 라이브러리로 분리할 수 있다.
# 2026-12-10 update: launch conflict investigation

## Current result

- The duplicate Office logs on domain 68 showed overlapping Schedule nodes and clock bridges, stale per-domain schedule state reuse, Fleet Manager `22011` conflict, trajectory server `8006` conflict, and approximately ±1.796e9 second delay messages.
- The user directed the current tests to ROS_DOMAIN_ID 142. The 68 session is still present and was not stopped. Because localhost ports are shared across DDS domains, the isolated test used Fleet Manager `22012` and trajectory WebSocket `8007`.
- On domain 142, both TinyRobots registered and `/clock` advanced. Patrol `patrol.dispatch-cb580081fd` and Delivery `delivery.dispatch-2c7e35e30f` completed with movement and dispenser/ingestor success. No DDS index, delay, duplicate port bind, or Adapter segfault appeared in this validation log.
- Gazebo exited cleanly after a pre-shutdown pause request. Fleet Adapter, Fleet Manager and `rmf_visualization_building_systems` still exceeded launch shutdown grace and were SIGKILLed. Treat shutdown as partial until that child-process cleanup is addressed.

## Next session

1. Read this file and `docs/VALIDATION.md` before starting anything. Do not assume domain 68 is free; the existing Office/Web session must be checked and left intact unless its owner explicitly requests shutdown.
2. Use domain 142 for this project environment. If another service occupies the standard Office TCP ports, select free ports explicitly with `--fleet-manager-port` and `--trajectory-port`.
3. Investigate the upstream Python Fleet Adapter/Manager and visualization shutdown timeout. Keep the current verified Headless Patrol/Delivery result and logs intact.
4. After shutdown is reliable, test Headless↔GUI transition, PRIME NVIDIA GUI + RViz2, and Web on a matching domain. The current Dashboard/API stack remains domain 68 and must not be silently mixed with a domain 142 Office session.
5. Do not mark GUI/Web on domain 142 or clean shutdown as PASS until directly observed.
