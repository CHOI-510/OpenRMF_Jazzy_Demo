# OpenRMF_Jazzy_Demo

공식 데모와 시스템 의존성을 최소 변경으로 재현하는 독립 저장소다. [현재 상태](docs/NEXT_STEPS.md), [검증 기록](docs/VALIDATION.md), [변경 이력](docs/DEVLOG.md)을 먼저 읽는다.

- 기본 대상은 Ubuntu 24.04, ROS 2 Jazzy underlay, Gazebo Harmonic, 공식 Office Demo다. `dependencies.repos`를 공식 demo checkout의 단일 pin으로 유지한다. 범용 설치와 검증만 여기서 개발하고 팀별 지도 및 Fleet Adapter는 해당 프로젝트에서 개발한다.
- apt, Git, rosdep, Fuel 모델 캐시 및 다른 워크스페이스를 보존한다. `sudo`, 파괴적 Git 작업, 원격 저장소 생성·remote 지정·push는 승인 범위에 맞게 실행한다. OS, DNS, 방화벽, GPU 드라이버, swap, 사용자 초기화 파일을 임의로 수정하지 않는다.
- 배포 파일에 자격증명, 개인 경로, 다운로드 에셋, ROS 로그, build/install 결과를 포함하지 않는다. upstream 소스 변경과 라이선스 고지는 실제 변경분과 함께 별도로 관리한다.
- Office 합격에는 에셋 검증, 빌드, 증가하는 시뮬레이션 시간, 두 로봇 상태, 작업 ID에 대응하는 좌표 변화와 Patrol·Delivery 완료가 필요하다. GUI, Web, 다른 PC는 개별 증거로 판정한다.
- 작업 단위 종료 시 개발 기록, 검증, 다음 단계 문서를 갱신한다. Bash, YAML 및 Python 검사는 `tests/test_repository.sh`로 수행한다.
