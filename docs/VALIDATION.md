# 검증 기록

2026-12-11 최종 저장소 감사 기준: Ubuntu 24.04.5, ROS 2 Jazzy, Gazebo Sim 8.15.0, Bridge 1.0.25. 표의 이전 실행은 각 행에 기록된 DDS와 domain을 기준으로 한다. H05는 Cyclone DDS/domain 142다. 현재 실행 중인 Web/API 컨테이너는 아직 domain 68이므로 142 Office와 통신한다고 간주하지 않는다. 테스트 로그는 실행 워크스페이스에 보관하며 배포 커밋에서 제외한다.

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
| D01 | Gazebo GUI, 기본 Intel | `scripts/run_demo.sh office --gpu intel` | Intel renderer에서 Office 3D | 기본 renderer는 Intel UHD 630/Mesa 25.2.8. 과거 기본 OGRE2 화면은 검정, 소프트웨어 GUI client에서는 3D 표시 성공 | PASS (renderer 확인, 경고 원인 미확정) |
| D02 | Gazebo GUI, NVIDIA PRIME | `scripts/run_demo.sh office --domain 70 --gpu nvidia` | Gazebo GUI NVIDIA 등록 | PRIME preflight 성공. `gz sim gui` NVIDIA PID, 약 737 MiB VRAM. GUI OGRE2 load 확인. 화면 조작 응답은 미검증 | PASS (GPU process) |
| D03 | RViz2 통합 및 PRIME | Office launch, `--gpu nvidia` | 맵·graph·robot 표시 및 NVIDIA client | 기존 GUI 캡처에서 L1/lane/waypoint/두 로봇/Schedule 확인. 새 launch의 RViz NVIDIA PID 확인. 독립 실행은 OpenGL 4.6과 NVIDIA PID, 4 MiB VRAM | PASS (renderer; standalone map data N/A) |
| D04 | Traffic Editor | `traffic-editor <설치된 office.building.yaml>` | 원본 지도와 그래프 표시 | Qt 클라이언트에서 L1, 지도, lane, waypoint, charger와 door 확인 | PASS |
| D05 | RMF Web API 지도·Fleet | [RMF Web 실행](RMF_WEB.md) | L1 지도와 두 로봇의 Fleet state | Cyclone DDS, sim time, domain 68, port 18080에서 인증 REST 응답 200; L1, tinyRobot1/2 확인 | PASS |
| D06 | RMF Web API Patrol | REST Task API | 작업 접수, ID별 완료 및 실제 위치 변화 | `patrol.dispatch-e412d9e6dc`, tinyRobot2, completed, 위치 변화 14.955 m | PASS |
| D07 | RMF Web API Delivery | REST Task API | 작업 접수, ID별 완료 및 실제 위치 변화 | `delivery.dispatch-4575a75b45`, tinyRobot2, completed, 위치 변화 6.553 m. 이 Web task에서는 dispenser/ingestor 성공을 별도 확인하지 않았으며 CLI E2E는 C04/G01에서 확인 | PASS (이동/완료) |
| D08 | Dashboard HTTP 및 localhost bind | `scripts/rmf_web.sh up/status` | API 18080, Dashboard 3000 응답, 외부 bind 방지 | API `/openapi.json` 200, Dashboard `/` 200, Docker publish `127.0.0.1:3000`; 기존 8000 서비스 유지 | PASS |
| D09 | Web Dashboard UI 및 브라우저 Task 제출 | `http://localhost:3000` | 지도·로봇 marker 및 UI task request | 브라우저 automation host unavailable. 사용자가 실제 화면과 UI 버튼을 직접 확인해야 함 | NOT TESTED |
| D10 | Dashboard runtime URL config regression | `tests/test_dashboard_config.sh` | API 18080와 custom API port가 bundle에 반영되고 upstream 8000이 제거됨 | Fixture test가 18080과 18222, trajectory `ws://localhost:8006`, cache query를 검증 | PASS |
| D11 | 실제 browser-served Dashboard JS | `scripts/rmf_web.sh dashboard-restart`; `scripts/verify_dashboard_config.py` | Dashboard에서 제공하는 JS가 API 18080과 trajectory 8006 사용 | 응답 bundle `index-CCU-wIxA.js?rmf_config=104801640` 안에 `http://localhost:18080` 및 `ws://localhost:8006`; 기본 8000/8006 제거 | PASS |
| D12 | API login route resolution | `curl -i http://localhost:18080/user` | API route에 도달하고 로그인 요청이 다른 service의 404가 아님 | unauthenticated GET은 401 (route 존재); API container는 그대로 실행, Dashboard만 재생성 | PASS (route) |
| D13 | Dashboard-to-API CORS | GET/OPTIONS with Origin `http://localhost:3000` | Browser origin 허용, Authorization preflight 성공 | GET 401 + `access-control-allow-origin: *`; OPTIONS 200, GET/POST 및 Authorization 허용 | PASS (HTTP/CORS) |
| E01 | 저장소 정적 검증 | `tests/test_repository.sh` | syntax, 도움말, manifest, 문서 링크 | Bash/Python/YAML, CLI, pin, manifest, 문서 링크 로컬 검사 통과. GitHub Actions 실행은 아직 없음 | PASS (로컬) |
| F01 | 동일 PC 별도 워크스페이스 | `scripts/fetch_sources.sh`, `scripts/setup.sh` | 새 소스와 새 빌드 | GitHub에서 pin 가져오기, 캐시 재사용과 6개 설치, setup 재실행 및 Patrol·Delivery 완료 | PASS |
| F02 | 공백 포함 경로 | `scripts/build.sh --workspace "<공백이 있는 경로>"` | 에셋 검사와 패키지 설치 | 6개 패키지 및 149개 경로 확인. 이 경로의 런타임은 미검증 | PASS (빌드) |
| F03 | 다른 Ubuntu PC | 설치 및 전체 검증 절차 | 동일 결과 | 다른 PC 및 깨끗한 OS에서 실행 기록 없음 | NOT TESTED |
| G01 | 추가 headless regression | `./scripts/validate.sh office --domain 69 --task-timeout 180` | `/clock`, 두 로봇, Patrol/Delivery 이동 및 완료 | `/clock` 진행, tinyRobot1 Patrol `patrol.dispatch-697115c589` 10.314 m 완료. Delivery `delivery.dispatch-98677dd0da` 6.629 m, dispenser/ingestor status 1, 완료. 로그 `.rmf-poc/gpu-followup/headless` | PASS |
| G02 | PRIME renderer preflight | PRIME `glxinfo -B`; `run_demo office --gpu nvidia --show-args` | NVIDIA renderer 확인 후 launch 준비 | `on-demand`, modesetting/NVIDIA-G0, GTX 1050 Ti Max-Q OpenGL 4.6, preflight 통과 | PASS |
| G03 | PRIME Office GUI 자원 표본 | domain 70 Office GUI, 50초 제한 | Gazebo/RViz NVIDIA PID 및 VRAM | GPU 31%, 총 858 MiB, Gazebo GUI 737 MiB, RViz 14 MiB, RAM available 8.9 GiB. 종료 중 일부 upstream process는 SIGTERM 단계로 종료 | PASS (GPU process; UI 응답 NOT TESTED) |
| G04 | RViz standalone GLX | Office RViz config, PRIME, 8초 표본 | RViz 단독 NVIDIA client | OpenGL 4.6, RViz PID, 4 MiB VRAM/1% GPU 표본, SIGINT 종료 코드 0 | PASS (renderer only) |
| G05 | GNOME Wait / Force Quit 원인 | 실제 화면 관찰 및 동일 조건 비교 | 경고 재현 여부와 응답성 | 프로세스·렌더러는 확인했으나 화면 경고 및 대화형 응답을 관찰하지 못함. 원인 미확정 | NOT TESTED |
| G06 | Headless server에 Gazebo GUI-only 연결 | `gz sim -g --render-engine-gui ogre2`, 기존 partition 72 | 기존 서버 scene 표시 및 NVIDIA GUI PID | 실행 시점에 접속 가능한 Gazebo server가 확인되지 않음. 제한된 server 시도 로그에는 `getifaddrs` 및 DDS `Operation not permitted`; `/clock` 없음. GUI PID는 생겼으나 렌더러 VRAM 1 MiB, 장면 연결을 입증하지 못함. server launch 종료 | FAIL (server prerequisite) |
| H01 | 2026-12-10 GUI 통합 시도 로그 진단 | GUI launch log 17:01:29와 직전 launch 16:59:34 비교 | 단일 schedule/manager와 일관된 sim clock | 두 Office launch가 116초 이내에 겹쳤다. 두 schedule node ID, 두 `/clock` bridge, 기존 runtime session 재사용이 로그에 보인다. 두 번째 Fleet Manager `22011` bind 실패, TrajectoryServer `8006` 초기화 실패, 이전 tinyRobot schedule과 비교한 ±1796889582s 오류 확인 | FAIL (중복 launch 확인) |
| H02 | Cyclone 기본 인덱스와 프로젝트 XML | `scripts/validate.sh office --domain 142 --fleet-manager-port 22012 --trajectory-port 8007` | 프로젝트 DDS 설정으로 launch, discovery와 task | Jazzy RMW default auto/32 확인, domain 142에서는 프로젝트 XML 자동 선택, 두 로봇/Task E2E 성공. 별도 Cyclone diagnostic trace에서 실제 최고 participant index는 수집하지 않음 | PASS (RMW launch/discovery; index count NOT MEASURED) |
| H03 | 사용자의 domain 변경 및 현재 포트 충돌 | 승인된 host `ps`, `ss`, ROS topic 조회 | domain 142만 시험하고 domain 68 외부 세션 유지 | 사용자가 68 대신 142를 지정했다. 별도 기존 domain 68 Office session은 계속 실행 중으로 확인되며 22011/8006을 점유. 해당 세션과 Web API/Dashboard를 건드리지 않고 142에 22012/8007 사용 | PASS (domain isolation) |
| H04 | 실행기 및 설정 회귀 검사 | `bash tests/test_repository.sh` | lock, per-run state, configurable ports, supervisor, URL bundle tests 통과 | 중복 lock, 지정 manager port config 생성, Dashboard custom port 설정 및 supervisor signal test 통과 | PASS (local) |
| H05 | Domain 142 Headless E2E | `ROS_DOMAIN_ID=142 RMW_IMPLEMENTATION=rmw_cyclonedds_cpp ./scripts/validate.sh office --domain 142 --fleet-manager-port 22012 --trajectory-port 8007 --task-timeout 180` | single `/clock`, 2 robots, Patrol/Delivery movement and completed | `/clock` 20ms에서 710ms, tinyRobot1/2 100%, Patrol `patrol.dispatch-cb580081fd` 10.316m 완료, Delivery `delivery.dispatch-2c7e35e30f` 6.629m 이동·dispenser/ingestor SUCCESS 및 완료. Log `.openrmf-demo/validation.sVaYLR` | PASS (tasks) |
| H06 | 기존 domain 68 실행 보존 | host `ps`, `ss`, 68/142 topic info | 기존 세션은 건드리지 않고 142에서 충돌 없이 실행 | 현재 68 세션이 22011/8006을 쓰고 있어 142에 비점유 22012/8007을 지정했다. 실제 active domain68 session은 중지/수정하지 않음 | PASS (preserved) |
| H07 | Gazebo 및 ROS child 정상 종료 | validation launch signal/shutdown log | Gazebo clean exit, no Slotcar abort | Gazebo paused with WorldControl then `process has finished cleanly`; Slotcar guard-condition abort 재발 없음. Fleet Adapter/Manager 및 building-systems visualizer는 launch의 5s SIGINT+10s SIGTERM timeout 후 SIGKILL됨 | PARTIAL (Gazebo clean; 3 ROS children forced) |
| H08 | Full GUI/RViz PRIME + Web on domain 142 | GUI Office launch, browser Dashboard and Task request | map, robots, realtime status, task completion and normal shutdown | no GUI/Web 142 session was run; 68 API/Dashboard runtime was preserved. PRIME OpenGL was verified in earlier separate session only | NOT TESTED |
| H09 | Headless↔GUI profile transition | domain142, custom ports | repeated operation and complete child cleanup | Existing user session occupies default local ports; custom-port Headless only tested. GUI profile/return transition remains pending | NOT TESTED |
| H10 | Project default ROS domain | `scripts/run_demo.sh --help`; isolated runtime guard test | New project commands default to 142 | Demo/Web launcher, environment example and isolated lock fixture use 142. Active pre-existing Web containers remain configured for 68 until explicitly restarted | PASS (configuration); live Web on 142 NOT TESTED |
| H11 | Default middleware and Gazebo partition | `tests/test_runtime_guards.sh` | Office and RMF Web defaults align on Cyclone DDS/domain 142 and unique Gazebo partition | Static regression asserts Office RMW Cyclone, domain 142, and `rmf-office-poc-142`; no new runtime session launched in this audit | PASS (configuration); fresh install runtime NOT TESTED |

Patrol은 `(10.433, -5.575)`에서 `(20.619, -3.990)`로 이동했다. Delivery는 그 위치에서 출발해 `(20.947, -7.543)`에서 완료됐다. 최대 변위는 각 작업 시작점에서 관측 좌표까지의 최댓값이다. 두 로봇을 관측했으며, 위 일반 dispatch 작업은 모두 `tinyRobot1`에 배정됐다. 별도 교통 검증에서는 서로 반대 순서의 Patrol을 두 로봇에 직접 배정했다. Schedule 로그의 `Resolved negotiation [0]: 0:1 1:1`과 각 작업의 완료를 확인했다.

새 headless 표본은 available RAM 10 GiB, swap 0, ZRAM 352 KiB, NVIDIA 5 MiB/0%였다. PRIME GUI 표본은 available RAM 8.9 GiB, NVIDIA 858 MiB/31%였다. 이는 단일 시점 값이며 평균 또는 최대치가 아니다. Force Quit 진단은 [성능 문서](PERFORMANCE.md)를 참조한다. APT 버전은 [환경](ENVIRONMENT.md), 에셋 검증은 [에셋](ASSETS.md), 재실행은 [설치](INSTALLATION.md)를 참조한다.

같은 PC 별도 워크스페이스에서 APT의 Pydantic 1.10.14가 우선 로드되도록 하여 다시 실행했다. Patrol `patrol.dispatch-aeebd8bf97`과 Delivery `delivery.dispatch-6bdd4f498f`의 완료와 각 시설 결과를 독립 검증했다. 테스트는 기존 호스트 underlay와 모델 캐시를 재사용했다. 다른 시스템에서의 완전한 신규 설치 결과는 아직 없다.

Web 최초 시도에서는 기존 서비스가 사용하던 8000으로 잘못 연결됐다. Chrome Console에서 `/user`가 8000에 요청되는 것을 확인한 후 고정 dashboard image의 JS bundle에 API 기본값 8000이 남아 있음을 발견했다. container entrypoint patch 뒤 브라우저 제공 bundle의 `/user` base는 18080이며, unauthenticated `GET /user`가 401로 돌아와 API route에 도달함을 확인했다. 이 401만으로 로그인 성공이나 Dashboard UI 로그인 완료를 뜻하지 않는다. 기존 API service와 다른 프로젝트 8000은 유지했고 Dashboard 컨테이너만 교체했다. API로 직접 확인한 결과와 브라우저 UI 결과는 별도로 기록한다.

Web API task request는 Dashboard 버튼을 사용한 검증이 아니다. REST API로 Patrol과 Delivery를 제출한 별도 실행에서 두 작업 ID의 `completed` 상태와 각각 14.955 m, 6.553 m의 Fleet 위치 변화를 확인했다. API와 Dashboard는 고정 digest의 Jazzy nightly image로 기동했다. 재기동 후 API는 18080, Dashboard는 `127.0.0.1:3000` loopback에 bind됐고 양쪽 HTTP endpoint가 200을 반환했다. 이 시점에는 Office 시뮬레이션이 종료돼 있을 수 있으므로 지도/로봇 상태의 현재 표시에는 아래 Headless launch가 함께 필요하다.

수동 브라우저 확인은 [RMF_WEB.md](RMF_WEB.md)의 3개 터미널 명령으로 실행한다. 터미널 1에서 `rmf_web.sh up`, 터미널 2에서 Web `server_uri`를 포함한 Headless Office, 터미널 3에서 필요 시 CLI task request를 사용한다. UI에서 실제 task를 제출하면 Dashboard에 나온 ID를 API `/tasks/{id}/state`와 Fleet 위치 변화로 대조하고 완료를 기록한다.
