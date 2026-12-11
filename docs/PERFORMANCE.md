# GUI 성능과 GPU 진단

## 장비와 측정 기준

검증 장비는 i7-8750H 6C/12T, RAM 24 GB, Intel UHD 630, NVIDIA GTX 1050 Ti Max-Q 4 GB, Ubuntu 24.04.5, PRIME `on-demand`, X11이다. 드라이버는 580.196.07이다. 제공된 사용자 관측(2026-12-10 11:04–11:06)에서 기본 GLX renderer는 Intel Mesa 25.2.8이었다. NVIDIA 전용 VRAM은 5 MiB이고 GPU utilization은 0%였다. `llvmpipe`는 아니었다.

## 실행별 측정 결과

2026-12-10, 도메인 69 Headless 자동 검증에서 Office launch가 `/clock`, tinyRobot1/2, Fleet Manager/Adapter, Dispatcher, Schedule, Bridge를 모두 올렸다. Patrol `patrol.dispatch-697115c589`은 tinyRobot1이 10.314 m 이동해 완료했다. Delivery `delivery.dispatch-98677dd0da`는 6.629 m 이동했고 coke_dispenser와 coke_ingestor가 각각 success code 1을 반환한 후 완료했다. 테스트가 끝나면서 소유한 launch 프로세스가 종료됐다. 표본에서 RAM available 10 GiB, swap 0 B, ZRAM 약 352 KiB, NVIDIA 0%, 5 MiB였다. Headless server는 GUI 렌더링을 하지 않으므로 이 GPU 결과는 예상과 일치한다.

별도 50초 제한 GUI 실행은 도메인 70, Open-RMF Office 기본 OGRE2 GUI와 RViz2를 한 번에 시작했다. `nvidia-smi` 표본에서 `gz sim gui`가 약 737 MiB, `rviz2`가 약 14 MiB를 사용하며 두 프로세스 모두 NVIDIA 그래픽 프로세스로 등록됐다. GPU utilization 31%, 총 VRAM 858 MiB, RAM available 8.9 GiB였다. 이것은 PRIME Offload가 이 호스트에서 실제 동작한다는 확인이다. 테스트 종료 시 launch가 일부 프로세스 종료에 5초 이상 걸려 TERM으로 격상했다. 별도 OOM 또는 NVIDIA Xid 증거는 없었다.

Office RViz 설정을 standalone으로도 8초간 실행했다. `rviz2`가 X11에서 정상적으로 시작해 OpenGL 4.6을 보고했고, `nvidia-smi`에서 해당 PID를 NVIDIA graphics client로 확인했다. 표본은 4 MiB VRAM과 1% GPU utilization이었다. Ctrl+C에서 정상 종료 코드 0이었다. 이 standalone은 RMF 토픽이 없는 UI/renderer 확인이며 맵·로봇 표시 검증이 아니다. 맵과 로봇은 앞선 Office 통합 세션에서 렌더링 프로세스 등록을 확인했다.

기존 headless server에 GUI-only client만 붙이는 보조 시험은 완료하지 못했다. 별도 제한 server 실행에서 Gazebo가 `getifaddrs` 및 DDS socket `Operation not permitted`를 기록하고 `/clock`이 게시되지 않았다. 그 시점에는 접속할 수 있는 server가 없어 GUI-only client가 world scene을 로드했다고 판단할 수 없었다. 이 실행은 성공한 자동 Headless validation 또는 PRIME 통합 GUI의 성공 기록을 대체하지 않는다. 반복 전 launch 로그에서 server 및 Bridge가 정상이고 `/clock`이 증가하는지 먼저 확인한다.

동일 세션에서 Gazebo와 RViz가 같이 실행된 GUI 세션은 개별 앱 성능 비교가 아니다. `ps %CPU`는 프로세스 수명 평균치이므로 순간 부하의 증거로 사용하지 않는다. Force Quit 창의 유무와 화면 조작 응답은 이 API 세션에서 사용자 화면을 직접 관찰할 수 없어 검증하지 않았다. 따라서 해당 경고의 원인을 Intel renderer로 단정하지 않는다.

## 그래픽 상태 확인

```bash
prime-select query
xrandr --listproviders
echo "$XDG_SESSION_TYPE"
glxinfo -B
nvidia-smi
```

Ubuntu `mesa-utils`가 없다면 터미널에서 `sudo apt install mesa-utils`를 실행한다. 기본 Renderer가 Intel이면 Hybrid Graphics의 일반적 on-demand 설정일 수 있다. Intel의 `Unified memory`는 NVIDIA VRAM을 뜻하지 않는다. NVIDIA 사용 여부는 별도 `nvidia-smi`의 PID/VRAM 표본으로 검증한다.

PRIME Render Offload의 GLX 확인:

```bash
__NV_PRIME_RENDER_OFFLOAD=1 \
__GLX_VENDOR_LIBRARY_NAME=nvidia \
glxinfo -B
```

확인된 출력은 NVIDIA Corporation, GeForce GTX 1050 Ti with Max-Q, dedicated VRAM 4096 MiB, available 4027 MiB였다. 프로젝트 실행 시 같은 환경을 `./scripts/run_demo.sh office --gpu nvidia`가 해당 launch 프로세스 트리에만 설정한다. `--gpu auto`는 현재 환경을 보존한다. `--gpu intel`은 실행 트리에서 PRIME/Mesa 선택 변수를 해제하고 실제 Intel GLX renderer를 검사한다. Intel/NVIDIA profiles는 `glxinfo -B`의 renderer가 선택한 vendor와 일치하지 않으면 launch 전에 실패한다. NVIDIA 하드웨어가 없는 PC는 `auto`를 사용한다.

Gazebo Harmonic에서 `gz sim -g`는 GUI-only client다. 이미 해당 partition의 서버가 실행 중일 때 연결하는 용도다. `gz sim -s`는 server-only이며 Gazebo GUI의 GL을 확인하지 않는다. GUI 클라이언트만 다시 실행할 수 없고 서버도 없다면 별도 서버가 필요하므로 중복 Office launch를 실행하지 않는다. 이 검증에서는 실행 중 서버가 없는 것을 확인한 뒤 격리된 도메인 70에 Office launch 하나를 제한 시간으로 실행했다. CLI의 확인된 렌더러 기본값은 OGRE2였다.

## Force Quit 진단 순서

1. 경고가 표시된 시각과 Gazebo/RViz 창, 로봇 이동 및 `/clock` 진행 여부를 기록한다. 테스트는 무한 대기 대신 `scripts/office_probe.py`의 75초 준비 및 180초 task timeout을 사용한다.
2. `free -h`에서 `available`을 본다. `free` 메모리만으로 RAM 부족이라 결론내리지 않는다. `swapon --show`, `zramctl`에서 실제 swap 사용량을 본다.
3. `top` 또는 `vmstat 1`로 시간에 따른 CPU·run queue를 관찰한다. `ps %CPU`는 누적 평균일 수 있다.
4. `glxinfo -B`로 기본 GL renderer를 식별한다. `nvidia-smi`를 한 번 더 찍어 Gazebo GUI/RViz PID, VRAM과 utilization을 본다. Headless mode에서는 NVIDIA 그래픽 사용을 기대하지 않는다.
5. 테스트 도메인에서 `/clock` 증가, `gz model --list`, fleet state, task ID와 마지막 status를 기록한다.
6. `journalctl -k -b --no-pager | grep -Ei 'oom|out of memory|killed process|NVRM|Xid'`와 Gazebo/ROS 로그를 확인한다. OOM/Xid가 없으면 원인을 그쪽으로 추정하지 않는다.
7. 한 번에 GPU profile 하나만 비교한다. NVIDIA는 지원 호스트에서 `--gpu nvidia`; 기본은 `--gpu auto`. GUI-only client를 쓸 때는 기존 동일 `GZ_PARTITION` 서버와 증가하는 `/clock`을 확인한다. 시스템 전체 `prime-select`, Xorg 설정, driver를 변경하지 않는다.

현재 OOM Killer 및 NVIDIA Xid는 사용자가 제공한 커널 로그에서 확인되지 않았다. GNOME Wait / Force Quit의 원인 및 UI 응답성의 전후 비교는 미확정이다.

## 테스트 재현

Headless end-to-end:

```bash
./scripts/validate.sh office --domain 69 --task-timeout 180
```

NVIDIA GUI (별도 실행 중 Office 서버가 없을 때만):

```bash
./scripts/run_demo.sh office --domain 70 --gpu nvidia
```

두 실행은 각자 필요한 server를 띄운다. 기존 실행을 먼저 점검하고 같은 domain/partition의 서버 중복을 피한다. 첫 번째 실행의 foreground 프로세스 트리를 Ctrl+C로 종료한다. 기기별 결과는 [VALIDATION.md](VALIDATION.md)에 상태를 구분해 기록한다.
# DDS 및 시뮬레이션 시간 안정성

2026-12-10 보관된 GUI 통합 launch 로그에서 headless Office와 두 번째 GUI Office가 같은 Domain 68에서 약 116초 간격으로 동시에 실행된 사실을 확인했다. 두 Schedule node와 두 Gazebo `/clock` bridge가 생성됐고, 새 Fleet Manager의 `22011` bind 및 Schedule Visualizer의 `8006` TrajectoryServer 초기화가 충돌했다. 새 Schedule은 기존 공유 runtime 상태에서 tinyRobot 경로를 읽었고 System epoch 크기의 양·음 지연을 보고했다. 실행기 오류가 Fleet Adapter segfault와 같은 시각에 기록돼 있으나 segfault의 단독 원인은 아직 미확정이다.

이 재현 로그는 GPU가 두 실행을 만들었다는 근거가 아니다. 실패 과정은 동시 Office 세션과 포트 충돌로 설명되며 기존 PRIME GPU 검증은 별개로 유지한다. 수정된 실행기는 workspace/domain lock, `22011`/`8006` listener 및 `/clock` publisher preflight를 수행하고 실행별 `runtime-<domain>/sessions/<timestamp>-<pid>` 경로에서 Schedule 상태를 격리한다. 기존 상태 파일은 보존한다.

Jazzy 설치 Cyclone RMW 바이너리는 `ParticipantIndex=auto`, `MaxAutoParticipantIndex=32`를 포함한다. 프로젝트 config는 유한 상한 64를 설정한다. Cyclone의 기본 domain port block은 250개이며 domain 68에서 index 64의 unicast 포트는 24650 경계보다 낮다. `ParticipantIndex=none`은 다른 PC에서 필요한 unicast discovery를 끄므로 사용하지 않는다. 실행 profile은 환경 변수로만 적용되고, 기존 `CYCLONEDDS_URI` 값이 설정된 경우 덮어쓰지 않는다.

2026-12-10 사용자 정정 이후 domain 142에서 `rmw_cyclonedds_cpp`와 사용자 설정이 없는 조건에 프로젝트 XML이 선택되도록 하고, 별도 manager/trajectory ports 22012/8007을 써서 Headless Office를 검증했다. 두 로봇 state와 증가하는 clock, Patrol 및 Delivery 실제 이동과 완료가 확인됐다. `/clock` dual publisher와 ±1.796e9s delay는 해당 session에서 재현되지 않았다. Gazebo는 공식 `/world/sim_world/control` pause API 호출 후 clean exit했으며 abort는 재발하지 않았다. 다만 Fleet Adapter, Fleet Manager, building-systems visualizer는 upstream `ros2 launch`의 SIGINT/SIGTERM 유예 이후 SIGKILL되어 전체 종료는 PARTIAL이다. 이전 로그와 비교해 supervisor의 단계 종료 신호만으로 child Python shutdown 문제가 해결되지는 않았다.

domain 68에는 별도 기존 Office launch가 남아 있어 `22011`과 `8006`을 점유했다. 사용자가 지정한 142 검증은 비점유 22012/8007 포트로 격리했다. domain 68의 프로세스와 Web services는 중지하지 않았다. 142 GUI/RViz/Web 통합, 이후 Headless↔GUI 전환, 화면 응답성과 Force Quit 경고는 미검증이며 사용자의 직접 화면 응답도 확인하지 않았다.
