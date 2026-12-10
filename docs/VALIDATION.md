# 검증 기록

2026-12-10, Ubuntu 24.04.5, ROS 2 Jazzy, Fast DDS, 도메인 68에서 실행했다. Gazebo Sim 8.15.0과 Bridge 1.0.25를 사용했다. 테스트 로그는 실행 워크스페이스에 보관하며 배포 커밋에서 제외한다.

| Test ID | Test Case | Command | Expected Result | Actual Result | Status |
| --- | --- | --- | --- | --- | --- |
| A01 | 시스템 Python 및 Easy Full Control | `scripts/check_environment.sh` | 모든 import 성공 | Gazebo 8.15.0 및 시스템 import 성공 | PASS |
| A02 | 공식 태그 및 SHA | `scripts/fetch_sources.sh` | 2.3.0, 정확한 pin | `3aefa06`, 원본 Git 상태 깨끗함 | PASS |
| B01 | 외부·번들 모델 및 월드 | `scripts/verify_assets.sh --installed` | SDF와 참조 경로 존재 | 149개 경로 확인, Office 월드와 nav graph 존재 | PASS |
| B02 | Office 빌드 | `scripts/setup.sh` | 필요한 패키지 설치 | Office 패키지 6개 설치 | PASS |
| C01 | Gazebo, Bridge 및 시각 | `scripts/validate.sh office` | 월드, 모델, 증가하는 /clock | Gazebo 모델 목록 확인, /clock 0.02 → 0.64초 초기 표본 | PASS |
| C02 | Schedule, Dispatcher, Manager, Adapter와 상태 | 같은 검증의 ROS 그래프 및 상태 구독 | 두 로봇의 상태 확인 | 두 TinyRobot과 각각 초기 배터리 100%, Schedule 연결 | PASS |
| C03 | Patrol 할당·이동·완료 | 공식 `dispatch_patrol -p coe lounge -n 1 --use_sim_time` | 같은 ID의 이동과 완료 | `patrol.dispatch-2f361b8956`, tinyRobot1, 최대 변위 10.309 m, 완료 | PASS |
| C04 | Delivery 및 설비 | 공식 `dispatch_delivery -p pantry -ph coke_dispenser -d hardware_2 -dh coke_ingestor --use_sim_time` | 같은 ID의 이동과 설비 성공 및 완료 | `delivery.dispatch-26c55ab8ab`, tinyRobot1, 최대 변위 6.627 m, 두 설비 SUCCESS와 완료 | PASS |
| C05 | 두 로봇 동시 주행 및 교통 협상 | [두 로봇 교통 검증](TASK_DISPATCH.md#두-로봇-교통-검증) | 두 Patrol 주행·완료 및 협상 결과 | tinyRobot1 10.309 m, tinyRobot2 15.068 m 최대 변위, 두 작업 완료, 협상 결론 메시지 2건 | PASS |
| D01 | Gazebo GUI | `scripts/run_demo.sh office` | 3D Office 장면 표시 | 기본 OGRE2는 3D 검은 화면. headless 서버에 OGRE 소프트웨어 클라이언트를 연결해 3D 벽과 가구 렌더링 확인 | PASS (대체 렌더러) |
| D02 | RViz2 | 같은 GUI 실행 | 지도, graph, 로봇 표식 | L1, lane, waypoint, 두 TinyRobot 및 Schedule 패널을 캡처에서 확인 | PASS |
| D03 | Traffic Editor | `traffic-editor <설치된 office.building.yaml>` | 원본 지도와 그래프 표시 | Qt 클라이언트에서 L1, 지도, lane, waypoint, charger와 door 확인 | PASS |
| D04 | RMF Web API | [RMF Web 실행](RMF_WEB.md) | 지도, 로봇, 작업 요청과 완료 | Cyclone DDS와 포트 18080에서 L1 지도, 두 로봇, Patrol `patrol.dispatch-9d6e8a47f1`의 5.109 m 이동과 완료 확인 | PASS |
| D05 | Web Dashboard 화면 및 클릭 | Dashboard 3000 | 실제 화면의 지도·로봇·작업 | HTML 200 확인. 브라우저 연결 도구를 사용할 수 없었음 | BLOCKED |
| E01 | 저장소 정적 검증 | `tests/test_repository.sh` | syntax, 도움말, manifest, 문서 링크 | Bash/Python/YAML, CLI, pin, manifest, 문서 링크 로컬 검사 통과. GitHub Actions 실행은 아직 없음 | PASS (로컬) |
| F01 | 동일 PC 별도 워크스페이스 | `scripts/fetch_sources.sh`, `scripts/setup.sh` | 새 소스와 새 빌드 | GitHub에서 pin 가져오기, 캐시 재사용과 6개 설치, setup 재실행 및 Patrol·Delivery 완료 | PASS |
| F02 | 공백 포함 경로 | `scripts/build.sh --workspace "<공백이 있는 경로>"` | 에셋 검사와 패키지 설치 | 6개 패키지 및 149개 경로 확인. 이 경로의 런타임은 미검증 | PASS (빌드) |
| F03 | 다른 Ubuntu PC | 설치 및 전체 검증 절차 | 동일 결과 | 다른 PC 및 깨끗한 OS에서 실행 기록 없음 | NOT TESTED |

Patrol은 `(10.433, -5.575)`에서 `(20.619, -3.990)`로 이동했다. Delivery는 그 위치에서 출발해 `(20.947, -7.543)`에서 완료됐다. 최대 변위는 각 작업 시작점에서 관측 좌표까지의 최댓값이다. 두 로봇을 관측했으며, 위 일반 dispatch 작업은 모두 `tinyRobot1`에 배정됐다. 별도 교통 검증에서는 서로 반대 순서의 Patrol을 두 로봇에 직접 배정했다. Schedule 로그의 `Resolved negotiation [0]: 0:1 1:1`과 각 작업의 완료를 확인했다.

GUI 실행 시 호스트 RAM 사용 약 11 GiB, swap 사용 0, 관측된 NVIDIA VRAM 5 MiB 및 사용률 0%였다. 이 샘플은 GUI가 NVIDIA로 가속됐다는 증거를 제공하지 않는다. APT 버전은 [환경](ENVIRONMENT.md), 모델 검증 방법은 [에셋](ASSETS.md), 재실행은 [설치](INSTALLATION.md)를 참조한다.

같은 PC 별도 워크스페이스에서 APT의 Pydantic 1.10.14가 우선 로드되도록 하여 다시 실행했다. Patrol `patrol.dispatch-aeebd8bf97`과 Delivery `delivery.dispatch-6bdd4f498f`의 완료와 각 시설 결과를 독립 검증했다. 테스트는 기존 호스트 underlay와 모델 캐시를 재사용했다. 다른 시스템에서의 완전한 신규 설치 결과는 아직 없다.

Web 최초 시도에서는 기존 서비스가 사용하던 8000으로 잘못 연결됐다. 18080 loopback으로 분리한 뒤 Dispatcher와 Fleet Adapter의 WebSocket을 확인했다. Fast DDS 컨테이너 조합에서는 지도 API가 404였다. Office와 API를 Cyclone DDS로 실행한 뒤 동일한 REST 지도·fleet·작업 검사를 통과했다. API로 직접 확인한 결과와 브라우저 결과는 별도로 기록한다.
