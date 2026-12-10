# OpenRMF_Jazzy_Demo

Ubuntu 24.04 LTS, ROS 2 Jazzy, Gazebo Harmonic에서 공식 Open-RMF 데모를 재현하기 위한 독립 프로젝트다. 시스템 패키지는 Jazzy 바이너리를 사용하고, 데모 소스는 공식 Jazzy 릴리스에 지정된 2.3.0 커밋을 별도로 가져온다. 기본 설치와 자동 검증 대상은 **Office**다. [Open-RMF](https://github.com/open-rmf/rmf), [Jazzy 릴리스 목록](https://github.com/open-rmf/rmf/blob/jazzy-release/rmf.repos)

같은 PC의 새 워크스페이스에서 설치를 반복하고 두 TinyRobot의 등록, Patrol과 Delivery의 이동 및 완료를 확인했다. 별도 시험에서는 두 로봇의 동시 Patrol과 교통 협상 결과를 확인했다. Gazebo, RViz2와 Traffic Editor 화면을 검증했다. RMF Web은 API를 통해 지도, 두 로봇 상태와 작업 완료를 확인했다. [검증 기록](docs/VALIDATION.md)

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

검증 명령은 Office 헤드리스 데모를 직접 시작하고, Patrol과 Delivery를 순서대로 제출한 뒤 작업 ID별 완료 상태, 위치 변화와 설비 응답을 확인한다. 실험은 기본 ROS 도메인 68과 별도 Gazebo partition을 사용한다. 이미 같은 Office가 실행 중이라면 해당 실행을 종료한 뒤 자동 검증을 시작한다. [실제 검증 결과](docs/VALIDATION.md)

직접 운영하려면 별도 터미널에서 실행한다.

```bash
./scripts/run_demo.sh office --headless
```

```bash
./scripts/dispatch_task.sh office patrol --rounds 1
./scripts/dispatch_task.sh office delivery
```

Gazebo GUI와 RViz2를 함께 띄우려면 그래픽 세션에서 `./scripts/run_demo.sh office`를 실행한다. foreground 실행은 해당 터미널의 Ctrl+C로 종료한다. 데모와 작업 터미널에서 같은 `--domain` 및 `--workspace`를 사용한다. [설치와 실행](docs/INSTALLATION.md)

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
