# 개발 이력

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
