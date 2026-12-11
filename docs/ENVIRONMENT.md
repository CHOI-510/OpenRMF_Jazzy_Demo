# 검증 환경

Ubuntu 24.04.5 Noble, Python 3.12 시스템 인터프리터, ROS 2 Jazzy 바이너리 underlay와 별도 colcon overlay를 사용했다. 현장 장비는 i7-8750H, RAM 24 GB, GTX 1050 Ti 4 GB 구성이다. 32 GiB SSD swap, 8 GiB LZ4 ZRAM은 검증 호스트의 설정이다. GPU 드라이버 580.196.07과 Docker CLI 29.10.1은 해당 장비에서 관측했다.

| 패키지 | upstream 버전 |
| --- | --- |
| `gz sim` | 8.15.0 Harmonic |
| `ros-jazzy-ros-gz-bridge` | 1.0.25 |
| `ros-jazzy-rmw-cyclonedds-cpp` | 2.2.4 |
| `ros-jazzy-rmf-dev` | 0.1.0 |
| `rmf-fleet-adapter`, Python adapter | 2.7.2 |
| `rmf-task`, `rmf-traffic` | 2.5.1, 3.3.3 |
| `rmf-traffic-editor`, `rmf-building-map-tools` | 1.9.2 |
| `rmf-visualization` | 2.3.2 |
| FastAPI, Pydantic, Uvicorn | 0.101.0, 1.10.14, 0.27.1 |
| Flask-SocketIO, Socket.IO, wsproto | 5.3.6, 5.7.2, 1.2.0 |
| NumPy, PyProj, Requests, PyYAML | 1.26.4, 3.6.1, 2.31.0, 6.0.1 |

`rmf_demos`는 2.3.0이며 커밋은 [dependencies.repos](../dependencies.repos)에 있다. Jazzy 공식 소스 목록의 Traffic Editor 1.9.1 및 Simulation 2.3.2와 달리 호스트에는 각각 1.9.2 및 2.3.3 바이너리가 설치돼 있었다. 최신 차이는 실제 `dpkg-query`와 검증 실행으로 판단한다. [공식 Jazzy 릴리스 목록](https://github.com/open-rmf/rmf/blob/jazzy-release/rmf.repos)

표의 Pydantic 1.10.14는 APT 설치 버전이다. 최초 호스트 검증의 시스템 인터프리터는 `/usr/local`의 Pydantic 2.14.4를 우선 로드했다.

과거 일부 E2E 실행은 Fast DDS `rmw_fastrtps_cpp`로 검증했다. 최초 배포의 새 Office/Web 기본 profile은 Cyclone DDS `rmw_cyclonedds_cpp`, ROS domain 142, `rmf-office-poc-142` Gazebo partition 및 로컬 DDS discovery로 정렬했다. 2026-12-10에 기본 OpenGL은 Intel UHD Graphics 630 (Mesa 25.2.8)으로, PRIME on-demand와 providers `modesetting`, `NVIDIA-G0`를 확인했다. Offload 환경에서 NVIDIA GeForce GTX 1050 Ti with Max-Q, driver 580.196.07, OpenGL 4.6이 선택됐다. 해당 결과는 [성능 기록](PERFORMANCE.md)을 참조한다.

GPU 실행 선택은 `run_demo.sh --gpu auto|intel|nvidia`의 프로세스 범위 옵션이다. NVIDIA 프로필은 `mesa-utils`의 `glxinfo`와 `nvidia-smi`가 있어야 한다. CUDA, 전용 NVIDIA 모드, 드라이버 변경은 필수가 아니다. Hybrid Graphics 시스템이 아니거나 PRIME을 제공하지 않는 시스템은 `auto`를 사용한다. 메모리 판단은 `free`의 `available` 열을 기준으로 한다. 드라이버 버전, swap 및 ZRAM은 설치 전제 조건이 아니다.

RMF Web API와 Dashboard는 공식 `ghcr.io/open-rmf/rmf-web`의 Jazzy `jazzy-nightly` images를 사용하며 [config/versions.yaml](../config/versions.yaml)의 immutable SHA256 digest로 고정했다. 확인된 image 생성 시각은 2026-12-09 UTC다. 기존 Web stack은 Cyclone DDS, domain 68, simulation time을 사용하고 Dashboard는 호스트 loopback `127.0.0.1:3000`, API는 기존 서비스의 8000 대신 `127.0.0.1:18080`에 bind한다. 해당 Web stack은 그대로 유지했다. 사용자가 domain 68을 현재 시험에서 제외하고 142를 지정해, 새 Office E2E는 domain 142 및 WebSocket loopback test receiver로 검증했다. API의 runtime domain은 컨테이너 재기동 없이 142로 바꾸지 않았다.

ROS domain은 Gazebo/ROS의 분리만 제공하며 host TCP 포트는 분리하지 않는다. Office 기본 Fleet Manager `22011` 및 Schedule Trajectory WebSocket `8006`이 domain 68 세션에서 사용 중이면, domain 142에서도 같은 포트는 충돌한다. 독립 Office 시험은 `--fleet-manager-port 22012 --trajectory-port 8007`처럼 비점유 포트를 넘긴다. 실행기는 해당 Fleet Manager YAML을 새 ignored runtime session으로 복사해 포트 한 항목만 변경하고, 프로젝트 Office launch wrapper가 trajectory port를 전달한다. 다른 실행 세션이나 upstream 설치 파일은 변경하지 않는다.

신규 Office 실행 기본값은 ROS domain 142, Cyclone DDS, `rmf-office-poc-142` Gazebo partition이다. RMF Web도 기본적으로 domain 142와 Cyclone DDS를 사용한다. 실행 중인 이전 domain 68 컨테이너·프로세스는 재시작 전까지 설정을 유지하며, 142 세션과 연결되지 않는다.

재현성 한계: `rmf_demos` Git SHA와 Web image digest는 고정되어 있으나 Jazzy APT 의존성은 배포판 저장소의 설치 시점 버전을 사용하고 snapshot repository를 고정하지 않는다. Fuel 모델 파일은 manifest로 이름/파일 구조를 검사하지만 외부 Fuel revision digest를 고정하지 않는다. 동일 PC의 별도 workspace 설치는 통과했고, 깨끗한 OS 또는 다른 Ubuntu PC는 아직 검증하지 않았다.
