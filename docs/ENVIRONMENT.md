# 검증 환경

Ubuntu 24.04.5 Noble, Python 3.12 시스템 인터프리터, ROS 2 Jazzy 바이너리 underlay와 별도 colcon overlay를 사용했다. 현장 장비는 i7-8750H, RAM 24 GB, GTX 1050 Ti 4 GB 구성이다. 32 GiB SSD swap, 8 GiB LZ4 ZRAM은 검증 호스트의 설정이다. GPU 드라이버 580.196.07과 Docker CLI 29.10.1은 해당 장비에서 관측했다.

| 패키지 | upstream 버전 |
| --- | --- |
| `gz sim` | 8.15.0 Harmonic |
| `ros-jazzy-ros-gz-bridge` | 1.0.25 |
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

기본 테스트 환경은 Fast DDS `rmw_fastrtps_cpp`, 로컬 DDS discovery, 도메인 68과 별도 Gazebo partition이다. GPU GUI 테스트는 별도 확인이 필요하며 드라이버 버전, swap과 ZRAM을 설치 전제 조건으로 강제하지 않는다.
