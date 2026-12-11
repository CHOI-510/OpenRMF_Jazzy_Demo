# 설치 및 재현

1. Ubuntu 24.04에서 ROS 2 Jazzy 바이너리 underlay를 준비한다. 기본 ROS 설치 위치는 `/opt/ros/jazzy`다. [ROS 2 Jazzy 공식 설치](https://docs.ros.org/en/jazzy/Installation/Ubuntu-Install-Debs.html)
2. 소스를 받은 다음 저장소 루트에서 `./scripts/setup.sh`를 실행한다. 누락 패키지가 있다면 목록을 검토하고 `./scripts/setup.sh --install-apt`를 실행한다. APT 인덱스가 오래된 신규 시스템에서는 사용자 권한으로 먼저 `sudo apt update`를 실행할 수 있다. 첫 rosdep 설정이 필요하면 opt-in 모드가 `rosdep init`과 사용자 캐시 갱신을 수행한다. 기존 설정과 캐시를 재사용한다.
3. 설치는 Jazzy Gazebo vendor 패키지, Open-RMF 바이너리, Office Python import를 확인하고 `vcs import`로 Git pin을 가져온다. 기존 checkout의 SHA와 작업 트리를 먼저 확인한다. Office ROS 의존성 확인에 `rosdep`을 사용하며 별도 MQTT 데모 브리지 의존성은 이 범위에서 제외한다.
4. 프로젝트는 `~/.gazebo/models`와 `~/.pit_crew/model_cache.json`을 재사용한다. 에셋이 빠지면 Office용 공식 모델 다운로더를 호출한다. 파일과 참조를 검사한 뒤 colcon 빌드를 진행한다. 같은 CMake 패키지가 다른 지도도 생성하지만, 별도 데모의 Fuel 에셋은 요청하지 않는다. [에셋 검사](ASSETS.md)
5. 두 터미널에서 동일한 옵션을 적용한다. 한쪽에서 `./scripts/run_demo.sh office --headless`, 다른 쪽에서 `./scripts/dispatch_task.sh office patrol`을 실행한다. 실행 프로세스는 해당 foreground 터미널에서 Ctrl+C로 종료한다. 완전 자동 검증은 Office가 실행되지 않은 상태에서 `./scripts/validate.sh office`로 시작한다.

`--workspace PATH` 또는 `RMF_WORKSPACE`를 사용할 수 있다. 기본값은 저장소 내 `.workspace/`다. 빌드와 로그는 지정한 워크스페이스의 `.openrmf-demo/`에 저장한다. 기존 별도 overlay에서 실행하려면 `--overlay PATH/TO/install`을 전달한다. 적용할 셸 설정 예시는 [environment.env.example](../config/environment.env.example)에 있다.

직접 source가 필요하면 Jazzy underlay와 해당 빌드의 `local_setup.bash`를 순서대로 적용한다. 동일한 테스트 도메인과 Gazebo partition을 명시한다.

```bash
source /opt/ros/jazzy/setup.bash
source .workspace/.openrmf-demo/install/local_setup.bash
export ROS_DOMAIN_ID=142 ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp GZ_PARTITION=rmf-office-poc-142
ros2 launch rmf_demos_gz office.launch.xml --show-args
```

다른 PC에서 설치할 때는 Ubuntu/Jazzy 확인, APT·rosdep 확인, 소스 SHA, 모델 검사, 빌드, 헤드리스 검증, GUI와 Web을 순서대로 기록한다. 기본 설치의 APT 의존성은 설치 시점의 Jazzy 바이너리를 사용한다. 검증된 버전의 스냅샷은 [ENVIRONMENT.md](ENVIRONMENT.md)에 있다.
