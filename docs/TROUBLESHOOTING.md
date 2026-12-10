# 문제 해결

| 관측 오류 | 원인과 조치 | 재검증 |
| --- | --- | --- |
| `rosdep init`에서 기본 sources list가 이미 존재함 | 초기화 상태를 확인하고 기존 파일을 유지한다. 인덱스가 필요한 경우 일반 사용자로 `rosdep update`를 사용한다 | `rosdep check --from-paths .workspace/src --ignore-src --rosdistro jazzy --skip-keys python3-paho-mqtt` |
| 2.0.3의 `invalid choice: 'ignition'`, `ign: not found` | 오래된 생성 명령과 Jazzy/Harmonic CLI의 불일치다. 2.3.0 pin은 `gazebo`와 `gz sim`을 사용한다 | `git describe --tags --exact-match`, `gz sim --versions` |
| 태그 전환 시 Dashboard `main.json` 세 파일 충돌 | 옛 빌드 스크립트가 공항, 호텔과 Office JSON을 소스에서 다시 생성했다. diff를 확인하고 파일을 지정해 stash로 보관한 뒤 태그를 전환했다. 2.0.3 빌드 경로도 보관했다 | `git diff`, `git stash list`, `git status --short` |
| Fuel DNS 실패, 기본 URL은 HTTP 404 | 제한된 세션에서 DNS 실패가 발생했고 호스트에서는 DNS, HTTPS 및 모델 다운로드에 성공했다. 기본 URL 대신 API로 요청한다. 시스템 DNS와 방화벽을 유지한다 | `curl -fsS 'https://fuel.gazebosim.org/1.0/models?page=1&per_page=1'` |
| Fleet Manager의 `No module named 'fastapi'` | Ubuntu APT로 FastAPI, Pydantic, Flask-SocketIO, Uvicorn과 YAML/NumPy/PyProj/Requests를 설치한다. 프로젝트 설치 옵션은 `--install-apt`다 | `/usr/bin/python3 -c 'import fastapi, uvicorn, socketio, pydantic, numpy, pyproj, requests, yaml'` |
| 외부 모델 18종 누락 | 공식 Office 다운로더가 `~/.gazebo/models`에 모델을 설치한다. `~/.pit_crew/model_cache.json`은 목록만 저장한다 | `./scripts/download_assets.sh`, `./scripts/verify_assets.sh --installed` |
| `TeleportDispenser`, `TeleportIngestor`가 Fuel에 없음 | 두 모델은 upstream 번들이다. 다운로더의 `-i`로 번들 모델 경로를 먼저 검사한다 | 설치된 `rmf_demos_assets/models`와 월드 URI, 실행 시 설비 결과 확인 |
| `NO_DOWNLOAD_MODELS=ON` 빌드 성공과 월드 로딩 실패 | 진단 때는 다운로드 없는 빌드와 실제 모델 누락이 공존했다. 배포 방식은 Office 취득·검사 → 생성·빌드 → 설치 경로 재검사 순이다. 실패한 출력이 남은 경우 지도 빌드 패키지 경로를 보존한 뒤 새로 생성한다 | `./scripts/setup.sh`, `./scripts/verify_assets.sh --installed` |
| `getifaddrs`, DDS UDP 소켓 `Operation not permitted` | 제한된 세션은 Gazebo Transport와 DDS 로컬 소켓도 막았다. 승인된 호스트 실행으로 두 서비스가 연결되고 `/clock`이 증가했다 | 대상 도메인에서 `./scripts/validate.sh office` |
| 작업은 수락됐으나 상태 관측이 타임아웃 | 이 설치에서 수신 작업 상태는 설정된 WebSocket에 전달됐다. 자동 검증은 loopback 수신기를 시작하고 `server_uri`를 전달한다 | 작업 ID에 대응하는 WebSocket terminal state 및 ROS 이동 좌표 |
| `coke_dispenser_2`가 1m 안에서 음료를 찾지 못함 | 원본 월드의 추가 설비 인스턴스에서 관측됐다. 공식 Delivery는 첫 번째 `coke_dispenser`와 `coke_ingestor`를 사용한다 | 지정된 두 설비의 성공 응답이 동일 Delivery ID로 도착했는지 확인 |
| 종료 시 Fleet Manager가 즉시 끝나지 않음 | upstream Launch가 해당 프로세스에 정해진 순서로 종료 신호를 보냈다. 이 프로젝트의 실행은 소유한 프로세스 그룹에 한해 정리한다 | 새 테스트 전 22011 및 8006 포트 충돌 여부를 확인한다 |
| RMF Web WebSocket `Invalid HTTP status` | 8000을 기존 호스트 서비스가 사용했다. API의 bind와 public URL, Dashboard API URL, Office `server_uri`를 함께 18080에 맞췄다 | `/openapi.json`의 서비스 제목과 Dispatcher·Adapter 연결 로그 확인 |
| API WebSocket은 연결됐지만 `/building_map` 404 | Fast DDS 조합에서 대기·UDP 전용 설정으로도 재현됐다. Office와 API를 둘 다 Cyclone DDS로 실행한 구성에서 지도와 작업이 확인됐다 | 인증된 `/building_map`, `/fleets/tinyRobot/state`, API Patrol 완료 확인 |
| Gazebo 기본 3D 영역이 검은 화면 | 기본 GUI 로그에서 EGL DRI2 경고가 났다. 동일한 헤드리스 서버에 OGRE 소프트웨어 렌더링 클라이언트를 연결했다 | [대체 클라이언트 실행](TRAFFIC_EDITOR.md)에서 3D 벽·가구 표시 확인 |

[2.3.0 공식 의존성](https://github.com/open-rmf/rmf_demos/blob/2.3.0/rmf_demos_fleet_adapter/package.xml), [세부 모델 검사](ASSETS.md)
