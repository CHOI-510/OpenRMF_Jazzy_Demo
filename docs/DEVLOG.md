# 개발 이력

## 2026-12-10 · 프로젝트 ROS domain 기본값 정정

- 사용자가 domain 68을 사용하지 말고 142를 사용하라고 정정했다. Demo/Web 실행기 기본값, 환경 예시, README와 설치/Web 실행 예시, 격리된 lock fixture를 142로 변경했다.
- 실행 중인 domain 68 Office/Web 프로세스나 컨테이너는 중지·수정하지 않았다. 현재 Web 컨테이너의 domain은 기존 실행 설정대로 68이며, Web을 142 Office와 연결하는 통합 검증은 아직 하지 않았다.
- `bash tests/test_repository.sh`를 실행해 Bash/CLI/Python/YAML/문서 링크, dashboard URL fixture, Cyclone/session lock 및 supervisor 검사를 모두 통과했다. 이 과정에서 launcher, Web launcher와 환경 예시의 default 142를 고정 회귀 검사에 추가했다.

## 2026-12-11 · 최초 GitHub 배포 감사 구성 정렬

- 읽기 전용 검토에서 environment example의 domain 142와 Gazebo partition 68 불일치, Office launcher의 Fast DDS 기본값과 Web launcher의 Cyclone DDS 기본값 불일치를 확인했다.
- 신규 환경이 같은 로컬 Web profile을 사용하도록 Office 기본 RMW를 Cyclone DDS로, Gazebo partition 예시를 `rmf-office-poc-142`로 정렬했다. 실행 중인 기존 ROS 프로세스와 Web 컨테이너는 변경하지 않았다.
- `tests/test_runtime_guards.sh`에 domain/RMW/partition 기본값 검사를 추가했다. 이 변경 뒤 전체 정적 테스트를 실행한다.
- 전체 테스트 첫 실행에서 runtime lock fixture가 설치된 overlay/ROS graph에 종속되고, supervisor signal fixture가 handler 초기화와 SIGINT 사이에서 race할 수 있음을 확인했다. 잠금 함수를 별도 sourceable helper로 분리해 임시 디렉터리에서 직접 검사하고, supervisor fixture는 child가 handler를 설치한 뒤 ready marker를 쓰도록 수정했다. 두 테스트 모두 GitHub runner의 ROS/Gazebo 설치에 의존하지 않는다.
- `bash tests/test_repository.sh` 재실행이 exit 0으로 끝났다. Dashboard URL substitution, domain/port lock fixture, SIGINT supervisor fixture, Bash syntax/CLI, Python AST, YAML/pin/asset manifest 및 Markdown link 검사가 모두 통과했다. Gazebo 재실행 또는 전체 build는 이 감사에서 수행하지 않았다.
- 추가로 `--headless --gpu nvidia` 조합 검사가 Jazzy 플랫폼 검사 전에 잘못된 옵션을 거부하도록 순서를 조정했다. clean Ubuntu CI에서도 잘못된 옵션 테스트가 ROS 설치 오류에 가려지지 않게 한다.

## 2026-12-10 · domain 142 분리 검증 및 포트 충돌 회피

- 사용자가 domain 68을 쓰지 말고 142를 쓰도록 정정했다. 이미 domain68 `run_demo` launch가 별도 terminal에서 살아 있고 localhost `22011` Fleet Manager와 `8006` Schedule trajectory port를 사용 중임을 확인했다. 이를 소유 세션이라고 추정해 중지하지 않았고, Web API/Dashboard 및 8000 프로젝트도 그대로 두었다.
- ROS domain 변경만으로 TCP port가 분리되지 않는 점을 반영해 Office wrapper launch와 CLI에 `--fleet-manager-port`, `--trajectory-port` 옵션을 추가했다. 각 실행은 pinned upstream tinyRobot config에서 Fleet Manager port만 session-private YAML로 복사해 변경한다. Office launch wrapper는 해당 config와 visualization WebSocket port를 upstream launch 구성에 전달한다.
- domain142에서 Fleet Manager `22012`, trajectory `8007`, Cyclone XML profile, per-run schedule directory로 E2E를 수행했다. `/clock` 20ms→710ms, 두 robot 100%, Patrol `patrol.dispatch-cb580081fd` 10.316m 완료, Delivery `delivery.dispatch-2c7e35e30f` 6.629m 이동 및 dispenser/ingestor success/완료를 확인했다. 로그는 `.openrmf-demo/validation.sVaYLR`다. Delay/participant bind/Adapter segfault는 이 실행에서 발견되지 않았다.
- 종료 전 공식 Gazebo WorldControl pause 요청을 실행하자 Gazebo가 cleanly 종료됐고 기존 SlotcarPlugin abort는 재현되지 않았다. 다만 upstream ROS launch의 5초 SIGINT/10초 SIGTERM timeout 이후 fleet adapter, manager와 building-systems visualizer가 SIGKILL됐으므로 shutdown은 완전 clean으로 표시하지 않는다.
- 실행 스크립트가 같은 workspace/domain의 lock, 실제 선택된 Fleet/trajectory ports, `/clock` publisher를 검사한다. Cyclone 기본 인덱스 상한 32 대비 프로젝트 profile 64에서 E2E DDS discovery를 확인했으나 participant 최고 index는 계측하지 않았다. `tests/test_repository.sh`에 custom port config 및 duplicate lock, supervisor 회귀 검사를 포함했다.
- 사용자가 요구한 domain142 외 추가 GUI/PRIME/RViz/Web 142 E2E는 아직 미실행이다. 기존 68 세션과 API 18080/Dashboard3000은 계속 보존 중이다.

## 2026-12-10 · Office GUI/DDS 통합 launch 실패 분석

- 사용자가 보고한 Cyclone participant exhaustion, Schedule ±1796889582s delay, Fleet Adapter exit -11 및 GUI launch abort를 저장된 두 `launch.log`에서 조사했다. 16:59:34에 Office launch PID 187996이 시작되고, 첫 launch가 종료되기 전에 17:01:29에 두 번째 launch PID 189286이 시작되어 약 116초 겹쳤다.
- 두 로그의 Schedule node ID가 다르고 각 launch가 Gazebo `/clock` bridge를 시작했다. 두 번째 로그에서 이전 tinyRobot itinerary 기준의 ±1796889582s delay, Fleet Manager `127.0.0.1:22011 address already in use`, TrajectoryServer `8006` 초기화 실패를 확인했다. Fleet adapter의 dispatch award ordering error도 기록됐으며, 단독 segfault 원인은 추가 log evidence가 없어 확정하지 않았다.
- Cyclone Jazzy RMW shared library에서 `ParticipantIndex=auto`, `MaxAutoParticipantIndex=32` 기본값을 확인했다. 프로젝트 전용 `config/cyclonedds-office.xml`은 기본 방식 유지, 상한 64로 제한 확장한다. `CYCLONEDDS_URI`가 이미 정해진 사용자의 config는 덮어쓰지 않는다.
- `scripts/rmf_demo`의 Office launch에 workspace/domain 별 `flock` lock, `22011`/`8006` listener 확인, 기존 `/clock` publisher 확인을 추가했다. Runtime 상태는 timestamp/PID별 session directory로 격리한다. 기존 JSON, stash, schedule node state는 지우지 않았다.
- Host 상태 점검 시 Office/Gazebo/RMF process는 없고 domain 68의 `/clock` publisher count는 0, RMF API server subscription은 1이었다. API `18080`, Dashboard `3000`, 다른 서비스 `8000`을 유지했다.
- `tests/test_runtime_guards.sh`를 추가했다. XML 설정 검증 및 전체 host DDS XML parsing, guard 실행, 수정 후 profile별 Patrol E2E는 아직 실행/완료 처리하지 않았다. 사용자 GUI 응답 및 Force Quit 증상도 사용자 검증 대기다.

## 초기 환경과 2.0.3 시도 · 정확한 시각 미기록

사용자가 Ubuntu 24.04와 Jazzy, `ros-dev-tools`, `ros-jazzy-rmf-dev`를 준비했다. `rosdep init`은 초기 설정 파일이 이미 있는 것을 확인했고 `rosdep update`와 `colcon mixin update default`가 끝났다. 호스트는 SSD swap 32 GiB와 LZ4 ZRAM 8 GiB를 구성했다. `rmf_demos` 2.0.3 빌드는 `ignition` 하위 명령과 `ign` 실행 파일 불일치로 실패했다.

## 2026-12-10 · 소스와 환경 복구

- 태그를 공식 Jazzy 대상 2.3.0으로 바꿨다. 이전 빌드가 만든 Dashboard JSON 세 파일은 경로 지정 stash에, 이전 build/install/log는 별도 로컬 백업에 보관했다. 공식 소스의 origin을 유지했다.
- 초기 Codex 샌드박스는 Fuel DNS와 Gazebo/DDS 소켓에 접근하지 못했다. 다운로드를 끄고 7개 패키지를 설치한 진단에서는 월드 및 nav graph만 확인했고, FastAPI 누락과 외부 모델 18종을 확인했다.
- 사용자가 호스트에서 Office Python 의존성을 APT로 설치했다. `/usr/bin/python3` import가 성공했다. 호스트 Fuel DNS는 정상이고 기본 HTTPS URL은 404였으며, 실제 Fuel API의 18개 모델 다운로드가 성공했다. 소스 번들의 Teleport 설비 두 개를 확인했다.
- 이후 Codex가 `dpkg-query`, 시스템 Python import, Git 태그·SHA·status·stash, gz versions를 다시 검증했다. `curl`은 처음에 DNS 실패였고, 승인된 호스트 호출은 Fuel API에 성공했다.
- Office 모델 확보를 빌드와 분리했다. `colcon build --packages-up-to rmf_demos_gz rmf_demos_tasks --cmake-args -DNO_DOWNLOAD_MODELS=ON`으로 6개 패키지 설치에 성공했고 출처·경로·SDF와 mesh/texture 149개 경로를 검증했다.
- 최초 헤드리스 실행에서 두 로봇 등록과 증가하는 시간, patrol 수락과 이동을 관측했으나 ROS 토픽에서 terminal 상태를 받지 못했다. 공식 WebSocket `server_uri`에 loopback 수신기를 연결해 재실행했고 작업 ID별 Patrol·Delivery 완료와 설비 성공을 확인했다.
- 독립 저장소에 install/check/fetch/download/verify/build/launch/dispatch/validate 스크립트, 공식 SHA pin, Office 에셋 manifest, 문서, 라이선스 고지와 정적 CI를 작성했다. `vcs import`로 별도 워크스페이스에서 소스를 새로 받고 `./scripts/setup.sh`를 실행했다. 사용 가능한 호스트 APT 환경과 기존 모델 캐시를 재사용했다.
- 별도 워크스페이스에서 `./scripts/setup.sh`를 재실행해 캐시 재사용과 에셋 검사를 확인했다. 공백이 있는 별도 경로에서도 에셋 검사와 6개 패키지 빌드가 통과했다. 기본 별도 워크스페이스의 `./tests/test_office_demo.sh`는 APT Pydantic 1.10.14로 Patrol과 Delivery가 완료됐다.
- RViz2에서 L1과 두 로봇을 확인했고 Traffic Editor에서 L1, waypoint, lane, charger 및 door를 열었다. Gazebo 기본 3D 영역이 검게 표시돼 별도 클라이언트를 OGRE 소프트웨어 렌더링으로 연결했으며 3D Office를 확인했다.
- 로컬 `tests/test_repository.sh`에서 Bash·Python·YAML, help/오류 종료, pin, manifest, 문서 링크를 검사했다. 외부 원격 저장소 생성이나 push는 실행하지 않았다.
- 공식 Web Jazzy 이미지 두 개를 가져왔다. 호스트의 8000 충돌을 18080으로 분리했다. Fast DDS에서 지도 API 404를 확인한 뒤 Cyclone DDS로 전환해 L1 지도, 두 로봇 및 API Patrol 완료를 확인했다. Dashboard HTML 응답을 확인했으나 브라우저 세션 연결 오류로 화면은 미검증이다.
- 두 TinyRobot에 서로 반대 순서의 Patrol을 직접 제출해 두 로봇의 실제 위치 이동과 작업 완료를 확인했다. Traffic Schedule 협상 결론을 함께 수집했다. 배포 대상 40개 파일을 로컬 초기 커밋에 준비하고 체크아웃·로그·캐시·키가 추적 대상에서 제외되는 것을 확인했다.

## 2026-12-10 · PRIME 렌더링 진단과 headless 재검증

- 샌드박스 프로세스 조회에서는 Host RMF process가 보이지 않았다. 승인된 호스트 읽기 전용 조회에서도 `gz sim`, Fleet/Dispatcher, RViz 프로세스가 없고 도메인 68 `/clock`이 없음을 확인했다. 기존 headless 검증이 진행 중이지 않아 저장소 자동 검증기를 격리 도메인 69에서 재실행했다.
- `/clock`과 두 TinyRobot, Dispatcher, Schedule, Bridge, Manager, Adapter 노드를 확인했다. Patrol `patrol.dispatch-697115c589`은 tinyRobot1에서 10.314 m 이동 후 완료했다. Delivery `delivery.dispatch-98677dd0da`는 6.629 m 이동했으며 coke_dispenser와 coke_ingestor가 status 1을 각각 반환한 뒤 완료했다. 로그는 `.rmf-poc/gpu-followup/headless`다.
- 사용자가 제공한 기본 Intel UHD 630/Mesa renderer와 PRIME on-demand 정보를 확인했다. `__NV_PRIME_RENDER_OFFLOAD=1` 및 `__GLX_VENDOR_LIBRARY_NAME=nvidia`로 `glxinfo -B`가 GTX 1050 Ti Max-Q / OpenGL 4.6을 반환했다.
- domain 70에서 50초 제한으로 Office GUI launch를 실행했다. Gazebo GUI와 RViz2가 NVIDIA `nvidia-smi` 프로세스였다. 표본 GPU 31%, VRAM 858 MiB (Gazebo GUI 약 737 MiB, RViz 약 14 MiB), RAM available 8.9 GiB. Gazebo GUI가 OGRE2 plugin을 로드했다. 종료에서는 upstream 일부 프로세스가 SIGINT 5초 안에 끝나지 않아 SIGTERM으로 escalation 됐다.
- 별도 RViz2 실행은 OpenGL 4.6, NVIDIA PID와 4 MiB VRAM을 확인했고 SIGINT 정상 종료(0)를 기록했다. Headless 시 GPU는 5 MiB/0%로 회복했다.
- 실행기 `--gpu auto|intel|nvidia` 선택과 NVIDIA renderer preflight를 넣었다. README 및 `ENVIRONMENT.md`, `TROUBLESHOOTING.md`, `VALIDATION.md`, `PERFORMANCE.md`, `NEXT_STEPS.md`를 갱신했다. 실제 GNOME Wait/Force Quit 표시와 사용자 조작 응답은 이 환경에서 확인할 수 없어 원인은 미확정으로 남겼다.
- Gazebo GUI-only attach 보조시험을 시도했다. 첫 server 실행은 샌드박스 내에서 수행되어 `getifaddrs`/UDP `Operation not permitted`, adapter 실패를 기록한 뒤 종료했다. 호스트 허가로 다시 실행한 launch에도 Gazebo server와 `/clock`이 확인되지 않고 같은 소켓 제한 로그가 발생했다. GUI client만 1 MiB로 등록돼 scene attach 성공은 입증되지 않았다. 제한 실행은 종료했다. 검증표에는 prerequisite 실패로 기록하고 재시험은 정상 server 및 증가하는 `/clock` 확인 이후 진행한다.

## 2026-12-10 · RMF Web 로컬 배포와 공개 전 점검

- 공식 RMF Web Jazzy `jazzy-nightly` API 및 demo-dashboard 이미지를 digest로 고정하고 `scripts/rmf_web.sh`에 up/down/status/logs lifecycle을 추가했다. API는 같은 ROS domain, Cyclone DDS, simulation time으로 Office server URI에 연결한다. 이 호스트에서 8000이 별도 프로젝트의 API였으므로 RMF API는 18080을 사용하고 기존 서비스는 그대로 뒀다.
- 컨테이너 확인에서 기존 Dashboard host-network 설정이 모든 인터페이스에 3000을 열어 둔 것을 발견했다. Dashboard는 `127.0.0.1:3000` port publish로 재기동했다. API config는 `127.0.0.1:18080` bind를 유지한다. Dashboard HTML 및 API OpenAPI HTTP 200과 loopback binding을 확인했다.
- API REST에서 L1 building map, tinyRobot1/2 Fleet state, Patrol `patrol.dispatch-e412d9e6dc` (14.955 m)와 Delivery `delivery.dispatch-4575a75b45` (6.553 m)의 실제 Fleet 이동 및 completed state를 확인했다. 이는 Dashboard UI 버튼을 통한 request 검증과 구별한다. 사용자 Dashboard marker 및 UI request는 browser automation host unavailable로 미검증이다.
- `scripts/rmf_web.sh`는 양쪽 컨테이너 readiness를 기다리고, 정상 실행 중 재호출은 그대로 성공한다. `down`은 저장소 label이 일치하는 이 프로젝트의 ephemeral 컨테이너만 중지·제거한다. 포트 확인은 8000의 외부 서비스가 유지되고 RMF API 18080 및 Dashboard 3000이 localhost 전용인지 재검증했다.
- README, RMF_WEB, ENVIRONMENT, TROUBLESHOOTING, TRAFFIC_EDITOR, VALIDATION, NEXT_STEPS를 실제 명령과 함께 갱신했다. `Traffic Editor`에서 설치된 Office building YAML 위치, `nav` CLI 사용법과 RViz config 경로를 설치 결과에서 확인했다.
- `tests/test_repository.sh` 정적 검사, bash help/syntax, 환경 검사 및 설치 에셋 검증을 다시 실행했다. 149개 에셋 참조 경로가 확인됐다. 별도 workspace의 기존 Headless Patrol/Delivery 성공은 유지했으며 이 작업에서는 재빌드하지 않았다.
- 저장소 tracked list 및 ignore 규칙을 검토했다. `.workspace`, `.rmf-poc`, Python bytecode, Gazebo/Fuel cache, `build/install/log`는 제외 대상이다. 로컬 remote가 없고 push는 수행하지 않았다. 다른 PC clean install, Dashboard UI 및 GNOME Force Quit 사용성은 미검증 상태로 남겼다.

## 2026-12-10 · Dashboard 로그인 포트 오류 진단

- 사용자가 Chrome Console의 `GET :8000/user` 404를 보고했다. 기존 Web API는 localhost:18080에 응답하고, 다른 프로젝트의 포트 8000 service는 유지했다.
- Docker inspect에서 Dashboard container env에는 `RMF_SERVER_URL=http://127.0.0.1:18080` 및 `TRAJECTORY_SERVER_URL=ws://127.0.0.1:8006`이 들어 있었다. 하지만 고정 dashboard digest의 upstream entrypoint는 HTML template만 처리했고 template에는 URL placeholder가 없었다. `/opt/dashboard/assets/index-CCU-wIxA.js`에 `apiServerUrl:"http://localhost:8000"`, `trajectoryServerUrl:"http://localhost:8006"`이 남아 있었다. 이는 issue #1070에 보고된 환경변수 미반영 증상과 일치한다.
- `scripts/rmf_web_dashboard_entrypoint.sh`를 추가해 container 시작 시 정적 bundle의 기본 URL을 실제 env 값으로 치환하고 index JS URL에 cache query를 설정한다. 수정된 공식 이미지의 upstream entrypoint로 이어서 실행한다. `rmf_web.sh`의 Dashboard 런타임 검증은 container가 제공하는 실제 JS를 내려받아 API/trajectory URL과 기본값 제거를 검사한다.
- API port 변경 시 새 Dashboard bundle도 `http://localhost:$RMF_WEB_API_PORT`로 설정한다. API 컨테이너가 이미 다른 port로 실행 중인 경우 자동으로 중지하지 않고 명시적으로 `down`/`up`을 요구한다. Dashboard만 바꿀 수 있도록 `dashboard-restart`를 추가했다.
- `tests/test_dashboard_config.sh`에서 기본 문자열의 대체, 18080 및 18222 port 변경, trajectory URL, cache query를 확인했다. 고정 API 컨테이너의 시작 시각과 image digest가 유지된 상태에서 Dashboard container만 재생성했다. 새 container env는 `RMF_SERVER_URL=http://localhost:18080`, `TRAJECTORY_SERVER_URL=ws://localhost:8006`이다.
- 새 container의 upstream JS asset도 실제 수정됐다. root HTML의 script URL은 `/assets/index-CCU-wIxA.js?rmf_config=104801640`이고 HTTP로 내려받은 그 bundle에서 API 18080 및 trajectory 8006을 확인했으며 기본 port 8000과 8006 문자열은 제거됐다. `/user`에 unauthenticated GET 결과는 404가 아닌 401로 API login route에 도달했다는 것을 확인했다.
- Browser Origin `http://localhost:3000`의 `/user` GET 응답은 CORS allow-origin을 포함한 401이며, Authorization/content-type header를 포함한 OPTIONS preflight는 200이었다. 이는 URL/CORS 접근성 검증이며 browser 로그인 완료 결과는 아니다.
- 처음 작성한 browser bundle 검증기에서 cache query를 인식하지 못하는 오류가 나와 query를 허용하도록 수정했다. 그 후 실제 HTTP 검증이 통과했다. Chrome에서 강력 새로고침 후 로그인 완료 및 관제 화면 진입은 사용자의 browser UI에서 확인해야 한다.
