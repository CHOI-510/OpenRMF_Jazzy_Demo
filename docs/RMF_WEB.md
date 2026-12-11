# RMF Web localhost 프로파일

공식 Jazzy Docker 이미지를 이용해 API Server와 Dashboard를 Office 시뮬레이션과 분리해 실행한다. 현재 배포에 포함하지 않고, 기존 Open-RMF APT 바이너리와 `rmf_demos` 2.3.0을 그대로 사용한다. [공식 RMF Web Quick Start](https://open-rmf.github.io/rmf-web/), [API Server 설정](https://github.com/open-rmf/rmf-web/blob/main/packages/api-server/README.md)

## 이미지와 호환성

`config/versions.yaml`에 공식 `jazzy-nightly` 태그와 immutable digest를 기록했다. 태그는 변경될 수 있지만 실행 스크립트는 digest 주소를 사용한다. 사용 중인 이미지에는 Ubuntu 24.04 계열 image label과 2026-12-09 생성 시각이 있다.

| 구성 | 고정 이미지 |
| --- | --- |
| API Server | `ghcr.io/open-rmf/rmf-web/api-server@sha256:0b8c2aaca9f24254e6cf7c0d665f62b568bc7f46fd95fb7b822cad1a2b4c31c2` |
| Demo Dashboard | `ghcr.io/open-rmf/rmf-web/demo-dashboard@sha256:10f403c9c9c79a88482edbc43deb937a98d368f97c14bad8e618e755086efbaa` |

Open-RMF에서 Jazzy dashboard/API image tag를 제공한다. 기존 Jazzy `rmf_demos 2.3.0`과 Web API 간 ROS 통신은 별도 과거 시험에서 Cyclone DDS, 동일 ROS domain 68, 동일 시뮬레이션 시간 설정으로 검증했다. 현재 프로젝트 실행 기본 domain은 142다. Fast DDS 조합에서는 Dashboard 지도 API가 404였으므로 Web 프로파일의 RMW를 Cyclone DDS로 고정한다. 호스트에 Cyclone 패키지가 있어야 하며, 아직 없으면 `scripts/setup.sh --install-apt`가 해당 의존성을 설치할 수 있다. 공식 컨테이너에 Cyclone DDS가 들어 있다. 이미 실행 중인 Web 컨테이너는 재기동 전까지 기존 domain 68을 유지한다.

## 포트 설정 및 고정된 JavaScript 보정

이 digest의 upstream entrypoint는 `RMF_SERVER_URL`과 `TRAJECTORY_SERVER_URL` 환경변수를 읽고 HTML template을 처리하지만, 실제 `index-CCU-wIxA.js` 번들에는 `http://localhost:8000` 및 `http://localhost:8006`이 고정 문자열로 남아 있었다. 기존 Docker env 값은 `docker inspect`에서 보였지만 브라우저 JavaScript에는 적용되지 않아, 로그인 `GET /user`가 다른 프로젝트의 8000 API로 가서 404가 났다. Open-RMF의 [issue #1070](https://github.com/open-rmf/rmf-web/issues/1070)에도 같은 증상이 보고돼 있다. 공식 [Docker quick start](https://open-rmf.github.io/rmf-web/)는 변수를 container 시작 때 browser URL에 적용한다고 설명하지만, 이 고정 이미지 digest에서는 bundle 검사상 그대로 적용되지 않았다.

`scripts/rmf_web_dashboard_entrypoint.sh`는 공식 Dashboard 이미지의 시작 전에 정적 JS 안의 기본 URL을 실행 환경값으로 치환하고, index template의 JS URL에 설정값 기반 `rmf_config` query를 붙여 캐시된 예전 bundle을 피한다. 그 다음 upstream entrypoint를 실행한다. 이 수정은 공식 image를 다시 빌드하거나 RMF API/Gazebo/Fleet 프로세스를 건드리지 않는다. `rmf_web.sh`는 컨테이너 시작 후 브라우저가 가져오는 실제 JS bundle을 읽어 API 및 trajectory URL이 설정값과 일치하는지 검사한다.

실행 시 Dashboard에는 `RMF_SERVER_URL=http://localhost:${RMF_WEB_API_PORT}` 및 `TRAJECTORY_SERVER_URL=ws://localhost:8006`을 전달한다. 따라서 API port 변경은 새 Dashboard bundle에도 같이 반영된다. 이미 실행 중인 API 컨테이너 포트 설정이 요청한 값과 다르면 `up`은 안전하게 중단하고 `scripts/rmf_web.sh down` 후 새 port로 `up`하라고 안내한다. Dashboard만 갱신할 때는 API 상태와 환경변수를 확인한 뒤 `scripts/rmf_web.sh dashboard-restart`를 사용한다.

## 이 노트북의 포트

`0.0.0.0:8000`은 다른 ROS 프로젝트의 `robot-fastapi` 컨테이너가 점유하고 있고 `/openapi.json` 제목은 `Robot Control API`다. 이 서비스는 중지하거나 수정하지 않는다. 따라서 이 노트북에서 RMF Web API는 loopback `127.0.0.1:18080`에, Dashboard는 Docker의 loopback 포트 publish `127.0.0.1:3000`에 열린다. 두 서비스 모두 이 PC에서만 접근할 수 있다.

다른 PC에서 8000이 비어 있다면 아래와 같이 대신 사용할 수 있다. API와 Dashboard 주소, Fleet Adapter `server_uri`에 동일 포트를 사용해야 한다.

```bash
RMF_WEB_API_PORT=8000 \
RMF_ROS_DOMAIN_ID=142 \
RMF_RMW_IMPLEMENTATION=rmw_cyclonedds_cpp \
./scripts/rmf_web.sh up
```

## 실행

먼저 터미널 1에서 API와 Dashboard를 시작한다. Docker는 repository scripts가 고정 digest를 실행한다. Docker daemon 사용 권한이 있어야 한다.

```bash
cd /path/to/OpenRMF_Jazzy_Demo
RMF_WEB_API_PORT=18080 \
RMF_ROS_DOMAIN_ID=142 \
RMF_RMW_IMPLEMENTATION=rmw_cyclonedds_cpp \
./scripts/rmf_web.sh up
```

터미널 2에서 같은 domain/RMW로 GUI 없는 Office를 시작한다. 이 명령은 Gazebo server, Fleet Manager/Adapter, Dispatcher, Schedule 및 Bridge를 띄우지만 Gazebo GUI와 RViz를 시작하지 않는다.

```bash
cd /path/to/OpenRMF_Jazzy_Demo
ROS_DOMAIN_ID=142 RMW_IMPLEMENTATION=rmw_cyclonedds_cpp \
./scripts/run_demo.sh office --headless --domain 142 \
  --server-uri ws://localhost:18080/_internal
```

사용자가 직접 여는 주소:

- Dashboard: <http://localhost:3000>
- API docs: <http://localhost:18080/docs>
- OpenAPI: <http://localhost:18080/openapi.json>

터미널 3에서 작업을 제출할 수 있다. 별도의 CLI 제출은 domain과 RMW를 똑같이 설정한다.

```bash
ROS_DOMAIN_ID=142 RMW_IMPLEMENTATION=rmw_cyclonedds_cpp \
./scripts/dispatch_task.sh office patrol --domain 142 --rounds 1

ROS_DOMAIN_ID=142 RMW_IMPLEMENTATION=rmw_cyclonedds_cpp \
./scripts/dispatch_task.sh office delivery --domain 142
```

UI 로그인은 새 bundle 적용 뒤 다시 시도한다. 브라우저에서 `Ctrl+Shift+R`로 강력 새로고침하고, Network panel의 `index-*.js?rmf_config=...` 요청이 200인지 확인한다. 로그인 요청 `/user`가 `http://localhost:18080/user`로 향해야 한다. 404가 계속되면 DevTools Network에서 실제 request host를 확인하고 해당 Dashboard의 site data/cache를 지운 뒤 다시 연다. URL이 18080이어도 `/user`가 404라면 API route/image compatibility를 별도로 조사한다. 이 세션에서는 브라우저 UI 연결을 사용할 수 없어 화면에서의 재로그인은 사용자가 직접 최종 확인해야 한다.

작업은 Dashboard UI에서 직접 요청할 수 있다. Dashboard가 제출한 작업 ID를 기록한 다음, 같은 ID의 완료 상태와 Fleet 위치 이동까지 확인해야 UI task workflow를 PASS로 판정한다. 이 저장소에서는 REST API task로 Patrol/Delivery 완료는 검증했지만 Dashboard UI 버튼 요청은 별개이며 아직 검증하지 않았다.

## 상태, 로그와 종료

```bash
./scripts/rmf_web.sh status
./scripts/rmf_web.sh logs api
./scripts/rmf_web.sh logs dashboard
./scripts/rmf_web.sh dashboard-restart
./scripts/rmf_web.sh down
```

Demo는 별도 foreground 터미널에서 Ctrl+C로 종료한다. `down`은 이 저장소의 고유 이름과 project label이 일치하는 API/Dashboard 컨테이너만 멈추고 제거한다. 컨테이너에 사용자 저장 데이터는 없으며 API의 메모리 SQLite 작업 이력도 종료와 함께 사라진다. 다시 실행할 때 `up`을 사용한다. 이미 양쪽 컨테이너가 실행 중일 때 `up`은 성공 메시지를 반환한다.

## 현재 검증 범위

고정 digest의 bundle에서 기존 localhost 8000/8006 문자열을 직접 확인했고, 런타임 JS 치환 fixture test가 18080 및 변경 port 18222를 검증한다. Dashboard container의 실제 bundle/browser fetch도 새 시작 후 `verify_dashboard_config.py`가 검사한다. `/user`의 unauthenticated request가 API 18080에서 401로 돌아와 잘못된 8000 route 문제를 해결한 것을 확인했다. API REST로 L1 map, tinyRobot1/tinyRobot2 상태, 위치 변화 및 API 제출 Patrol과 Delivery의 완료도 확인했다. 브라우저에서 로그인 완료, 지도·robot marker 표시, 버튼으로 Patrol/Delivery를 제출하는 UI end-to-end는 browser 도구 연결을 사용할 수 없어 아직 사용자 확인 대상이다. [최종 테스트 표](VALIDATION.md)

테스트용 API auth와 signing key는 공식 데모 컨테이너 설정으로만 사용한다. 토큰, key 또는 사용자 인증정보를 저장소에 기록하지 않는다. 서비스를 외부 network에 노출하지 않는다.

## 문제 해결

- **8000 bind 실패**: 현재 호스트 다른 컨테이너가 사용한다. 컨테이너를 중지하지 말고 기본 18080을 쓴다. 다른 PC는 `ss -ltnp`로 먼저 확인한다.
- **Dashboard 지도 404 / fleet 비어 있음**: Office와 API container가 같은 `ROS_DOMAIN_ID`, `RMW_IMPLEMENTATION=rmw_cyclonedds_cpp`, localhost DDS discovery를 쓰는지 확인한다. Web은 sim time을 사용한다.
- **Task가 즉시 끝나거나 예약 시간 오류**: Demo simulation clock에 맞춰 server와 Dashboard simulation-time 설정을 유지한다. Official Web docs는 simulated scheduling 시간을 Unix epoch 이전으로 선택할 것을 안내한다.
- **API 기동 실패**: `./scripts/rmf_web.sh logs api`, `docker ps -a`, `curl http://127.0.0.1:18080/openapi.json`을 확인한다.
- **Dashboard 기동 실패**: `./scripts/rmf_web.sh logs dashboard`; localhost 3000 점유 여부를 확인한다.
- **WebSocket 상태 미연결**: Office launch에 정확히 `ws://127.0.0.1:<API_PORT>/_internal`을 설정하고 동일 API port를 Dashboard의 `RMF_SERVER_URL`에 사용한다.
