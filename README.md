# OpenRMF_Jazzy_Demo

Ubuntu 24.04 LTS, ROS 2 Jazzy, Gazebo Harmonic에서 공식 Open-RMF 데모를 재현하기 위한 독립 프로젝트다. 시스템 패키지는 Jazzy 바이너리를 사용하고, 데모 소스는 공식 Jazzy 릴리스에 지정된 2.3.0 커밋을 별도로 가져온다. 기본 설치와 자동 검증 대상은 **Office**다. [Open-RMF](https://github.com/open-rmf/rmf), [Jazzy 릴리스 목록](https://github.com/open-rmf/rmf/blob/jazzy-release/rmf.repos)

같은 PC의 새 워크스페이스에서 설치를 반복하고 두 TinyRobot의 등록, Patrol과 Delivery의 이동 및 완료를 확인했다. 별도 시험에서는 두 로봇의 동시 Patrol과 교통 협상 결과를 확인했다. Gazebo, RViz2와 Traffic Editor 화면을 검증했다. RMF Web은 API를 통해 지도, 두 로봇 상태와 작업 완료를 확인했다. [검증 기록](docs/VALIDATION.md)

> **Alpha: v0.1.0-alpha.1** — 개발과 환경 재현성 확인을 위한 사전 공개입니다. Domain 142와 RMF Web을 함께 실행한 검증, Dashboard 브라우저 로그인·UI Task Dispatch, ROS 종료 시 자식 프로세스 정리, Gazebo GUI 장시간 응답성, 다른 PC에서의 설치는 아직 완료되지 않았습니다. ROS APT 패키지와 Gazebo Fuel 모델 revision도 완전 고정하지 않았습니다. 항목별 결과는 [VALIDATION.md](docs/VALIDATION.md)를 확인하세요.

```mermaid
flowchart LR
    CLI[Task CLI] --> Dispatcher[RMF Dispatcher]
    Dispatcher --> Adapter[Office Fleet Adapter]
    Adapter <-->|Traffic itinerary| Schedule[Traffic Schedule]
    Adapter <-->|Local REST API| Manager[Office Fleet Manager]
    Manager <-->|ROS robot commands and state| Gazebo[Gazebo Harmonic]
    Gazebo -->|Clock bridge| ROS[ROS simulation time]
    Schedule --> RViz[RViz2]
    Adapter -->|WebSocket state| Web[Optional RMF Web]
```

## Quick start

Ubuntu 24.04에 Jazzy underlay가 있어야 한다. 원격 배포 이후 대상 주소는 `https://github.com/CHOI-510/OpenRMF_Jazzy_Demo`다. 원격이 준비되면 아래 git 명령으로 가져오고, 로컬 사본이 있으면 그 디렉터리에서 설치를 시작한다. APT 작업이 필요한 시스템에서는 설치 목록을 검토한 뒤 `--install-apt`를 추가한다.

```bash
git clone https://github.com/CHOI-510/OpenRMF_Jazzy_Demo.git
cd OpenRMF_Jazzy_Demo
./scripts/setup.sh
./scripts/validate.sh office
```

검증 명령은 Office 헤드리스 데모를 직접 시작하고, Patrol과 Delivery를 순서대로 제출한 뒤 작업 ID별 완료 상태, 위치 변화와 설비 응답을 확인한다. 프로젝트 기본 ROS 도메인은 142이며 별도 Gazebo partition을 사용한다. 이미 같은 Office가 실행 중이라면 해당 실행을 종료한 뒤 자동 검증을 시작한다. [실제 검증 결과](docs/VALIDATION.md)

직접 운영하려면 별도 터미널에서 실행한다.

```bash
./scripts/run_demo.sh office --headless
```

```bash
./scripts/dispatch_task.sh office patrol --rounds 1
./scripts/dispatch_task.sh office delivery
```

Gazebo GUI와 RViz2를 함께 띄우려면 그래픽 세션에서 `./scripts/run_demo.sh office`를 실행한다. foreground 실행은 해당 터미널의 Ctrl+C로 종료한다. 데모와 작업 터미널에서 같은 `--domain` 및 `--workspace`를 사용한다. [설치와 실행](docs/INSTALLATION.md)

Headless와 GUI profile을 전환하기 전 기존 Office launch를 Ctrl+C로 정상 종료한다. 실행기는 동일 workspace/domain의 중복 launch를 잠금으로 거부하며, Fleet Manager `22011`, TrajectoryServer `8006`, 기존 `/clock` publisher를 확인한다. 각 launch는 `.openrmf-demo/runtime-<domain>/sessions/` 아래 독립 상태 폴더를 사용해 지난 실행의 Schedule mirror 파일을 재사용하지 않는다. 다른 프로젝트 프로세스나 포트를 자동 종료하지 않는다. Cyclone DDS 실행에는 프로젝트의 `config/cyclonedds-office.xml`을 적용하며 auto participant index 검색 상한을 기본 32에서 64로 유한하게 늘린다. 시스템 설정은 바꾸지 않는다. [중복 실행 오류와 재검증 상태](docs/TROUBLESHOOTING.md)

같은 PC에서 다른 ROS domain의 Office가 이미 실행 중이어도 Fleet Manager/Trajectory 포트는 공유된다. 비점유 포트를 골라 별도 Office를 띄울 수 있다.

```bash
ROS_DOMAIN_ID=142 RMW_IMPLEMENTATION=rmw_cyclonedds_cpp \
  ./scripts/run_demo.sh office --headless --domain 142 \
  --fleet-manager-port 22012 --trajectory-port 8007
```

프로젝트의 기본 ROS domain은 142, RMW는 Cyclone DDS다. Web 연동 시 호스트 Office와 API 컨테이너가 같은 domain, RMW, simulation time을 사용해야 한다. 기존 dashboard/API 컨테이너가 domain 68로 실행 중이면 재구성되기 전까지 142번 Office 상태와 통신하지 않는다. 실행 중인 68 프로세스는 자동으로 종료하거나 변경하지 않는다.

Gazebo GUI와 RViz2를 NVIDIA PRIME으로 실행할 경우 `./scripts/run_demo.sh office --gpu nvidia`를 사용한다. 이 옵션은 실행 프로세스의 OpenGL offload만 설정하며 PRIME on-demand 시스템 설정은 그대로 둔다. 별도 작업 터미널에서 Patrol 또는 Delivery를 요청할 수 있다.

```bash
./scripts/run_demo.sh office --gpu nvidia --domain 142
# 다른 터미널에서 같은 domain 142로:
./scripts/dispatch_task.sh office patrol --domain 142 --rounds 1
./scripts/dispatch_task.sh office delivery --domain 142
```

### Headless + RMF Web

웹 관제를 사용하려면 Docker 기반 서비스와 headless 시뮬레이션을 아래처럼 실행한다. 이 PC에서는 기존 서비스가 8000을 사용하므로 API는 `localhost:18080`에 둔다. Dashboard 주소는 <http://localhost:3000>, API 문서는 <http://localhost:18080/docs>다. REST API에서 지도·로봇·작업 상태를 검증했다. Dashboard의 실제 브라우저 표시와 UI 작업 제출은 사용자가 확인해야 한다. 자세한 실행, 종료 및 검증 절차는 [RMF Web](docs/RMF_WEB.md)에 있다.

고정된 Dashboard 이미지의 JavaScript에는 upstream 환경변수와 별개로 `localhost:8000` 기본값이 포함되어 있었다. `rmf_web.sh`가 Dashboard 전용 startup wrapper로 실제 번들을 바꾸고, 서버가 브라우저에 제공하는 JS URL이 API port를 가리키는지 확인한다. container env만 확인해 해결 여부를 추정하지 않는다.

```bash
# 터미널 1
RMF_WEB_API_PORT=18080 RMF_ROS_DOMAIN_ID=142 \
RMF_RMW_IMPLEMENTATION=rmw_cyclonedds_cpp ./scripts/rmf_web.sh up

# 터미널 2
ROS_DOMAIN_ID=142 RMW_IMPLEMENTATION=rmw_cyclonedds_cpp \
./scripts/run_demo.sh office --headless --domain 142 \
  --server-uri ws://127.0.0.1:18080/_internal

# 터미널 3: 필요 시 CLI task dispatch
ROS_DOMAIN_ID=142 RMW_IMPLEMENTATION=rmw_cyclonedds_cpp \
./scripts/dispatch_task.sh office patrol --domain 142 --rounds 1
ROS_DOMAIN_ID=142 RMW_IMPLEMENTATION=rmw_cyclonedds_cpp \
./scripts/dispatch_task.sh office delivery --domain 142

# Docker의 RMF Web 서비스 종료
./scripts/rmf_web.sh down
```

기본 설정을 따르거나 선택적으로 Intel/default 또는 NVIDIA PRIME 렌더링을 지정할 수 있다. NVIDIA 옵션은 `mesa-utils`의 `glxinfo`와 `nvidia-smi`로 Offload 가능 여부를 먼저 확인한다.

```bash
./scripts/run_demo.sh office --headless --gpu auto
./scripts/run_demo.sh office --gpu intel
./scripts/run_demo.sh office --gpu nvidia
```

`auto`는 현재 세션의 그래픽 선택을 그대로 사용한다. `intel`은 이 실행 프로세스 트리에서 PRIME/Mesa 선택 변수를 지운다. `nvidia`는 이 실행 트리에서 PRIME Render Offload를 설정한다. 이 옵션은 시각화 애플리케이션에만 렌더러를 선택하며 RMF 핵심 구성은 GPU와 독립적이다. 사용 방법과 GTX 1050 Ti 측정은 [성능 및 GPU](docs/PERFORMANCE.md)에 기록했다.

## 저장소 구성 및 배포 범위

```text
config/       버전 pin, demo 목록, RMF Web 로컬 설정
demos/office/ Office 에셋 manifest와 사용 안내
scripts/     환경 확인, 설치, 소스/에셋, 빌드, 실행, dispatch, 검증, Web lifecycle
docs/        설치, 환경, 아키텍처, 에셋, 문제 해결, 성능, Web, 검증, 재개 문서
tests/       repository 정적 검사와 실제 Office E2E 실행 wrapper
.github/     정적 CI workflow
dependencies.repos  공식 rmf_demos Git commit pin
```

배포 저장소에는 이 프로젝트의 스크립트·문서·manifest만 포함한다. upstream `rmf_demos` checkout과 build/install/log, validation logs, Fuel/Gazebo cache는 기본 `.gitignore`와 해당 checkout 경로로 제외한다. Fuel 모델 파일을 Git에 복사하지 않고 스크립트로 사용자 cache에 다운로드한다. 외부 코드와 각 에셋의 재배포 조건은 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)를 확인한다. 테스트는 `tests/test_repository.sh`(쉘/Python/YAML/CLI/link 검사), `tests/test_dashboard_config.sh`(Dashboard bundle URL 치환과 dynamic port; repository 검사에서도 실행), `tests/test_office_demo.sh`(설치 검사 후 Office headless E2E)다.

## 데모 범위

| 데모 | Launch 지원 | 에셋 설치 |
| --- | --- | --- |
| Office | 기본 실행 및 자동 검증 | 18개 Fuel 모델을 검사하고 필요 시 다운로드 |
| Clinic, Hotel | 지정 launch 호출 | 각 지도 에셋 별도 설치 |
| Airport Terminal, Campus, Battle Royale, Triple-H | 지정 launch 호출 | 각 지도 에셋 별도 설치 |

지원 범위와 실행 검증 기록은 [VALIDATION.md](docs/VALIDATION.md)에 있다. 다른 데모의 작업 예시는 [TASK_DISPATCH.md](docs/TASK_DISPATCH.md)에 있다.

## 기술 문서

- [환경과 버전](docs/ENVIRONMENT.md), [아키텍처](docs/ARCHITECTURE.md), [Fleet Adapter](docs/FLEET_ADAPTER.md)
- [에셋](docs/ASSETS.md), [Traffic Editor](docs/TRAFFIC_EDITOR.md), [RMF Web](docs/RMF_WEB.md)
- [문제 해결](docs/TROUBLESHOOTING.md), [개발 기록](docs/DEVLOG.md), [재현성 및 다음 단계](docs/NEXT_STEPS.md)

지도·Navigation Graph, Fleet Configuration, Robot API와 UI를 각 팀의 별도 프로젝트에서 확장할 수 있다. 라이선스는 [Apache-2.0](LICENSE)을 적용하며, 외부 코드와 에셋은 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)를 따른다.
