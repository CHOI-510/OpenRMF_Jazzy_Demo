# Traffic Editor

Jazzy 바이너리 underlay를 적용한다. 원본 지도는 읽기 확인에 사용하고, 편집 실험은 이미지와 지도 YAML을 별도 작업 디렉터리에 함께 복사한다.

```bash
source /opt/ros/jazzy/setup.bash
source .workspace/.openrmf-demo/install/local_setup.bash
traffic-editor "$(ros2 pkg prefix --share rmf_demos_maps)/office/office.building.yaml"
```

설치된 Office 지도는 `maps/office` 하위가 아니라 `rmf_demos_maps` share 루트 바로 아래의 `office/office.building.yaml`이다. 이 환경에서 `traffic-editor` 실행 파일과 원본 지도 경로를 확인했다. 원본 Navigation Graph는 Traffic Editor의 지도 화면에서 waypoint/lane 그래프로 확인한다. 별도로 생성된 nav YAML이 필요하면 다음 명령을 쓴다.

Office에서 L1 이미지, 층 스케일, waypoint 이름과 lane 방향, charger와 dock, door를 확인한다. 다층 lift의 층 매핑은 Hotel 또는 Clinic을 별도로 선택해 원본을 확인한다. 그래프 생성을 재현하려면 원본이 있는 상태에서 아래 명령을 실행한다.

```bash
ros2 run rmf_building_map_tools building_map_generator nav \
  "$(ros2 pkg prefix --share rmf_demos_maps)/office/office.building.yaml" \
  /tmp/rmf-office-nav
```

이 명령은 `/tmp/rmf-office-nav`에 nav `.yaml`을 만들며, 원본 지도 파일은 수정하지 않는다.

RViz2에서는 Office 표시 구성을 불러오고 Fixed Frame `map`에서 floorplan, nav graph, fleet, schedule marker를 확인한다. 헤드리스 Office를 이미 실행 중이면 같은 ROS 환경에서 RViz2만 여는 방식도 가능하다.

```bash
rviz2 -d "$(ros2 pkg prefix --share rmf_demos)/include/office/office.rviz" \
  --ros-args -p use_sim_time:=true
```

통합 Office GUI launch는 Gazebo GUI와 RViz2를 함께 연다. Headless Office가 이미 실행 중인 상태에서 RViz만 별도로 붙일 경우 NVIDIA PRIME을 선택적으로 적용할 수 있다.

```bash
source /opt/ros/jazzy/setup.bash
source .workspace/.openrmf-demo/install/local_setup.bash
export ROS_DOMAIN_ID=142 RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia \
  rviz2 -d "$(ros2 pkg prefix --share rmf_demos)/include/office/office.rviz" \
  --ros-args -p use_sim_time:=true
```

[Traffic Editor 공식 저장소](https://github.com/open-rmf/rmf_traffic_editor)

## Gazebo GUI 대체 실행

OGRE2 기본 클라이언트에서 엔터티는 보이지만 3D 영역이 검게 나온 호스트에서는 서버를 헤드리스로 유지하고, 같은 partition에 별도 클라이언트를 연결했다. 아래 방식으로 Office 벽과 가구가 렌더링됐다. 설정은 클라이언트 프로세스에만 적용된다.

```bash
source /opt/ros/jazzy/setup.bash
source .workspace/.openrmf-demo/install/local_setup.bash
maps=$(ros2 pkg prefix --share rmf_demos_maps)
assets=$(ros2 pkg prefix --share rmf_demos_assets)
export GZ_PARTITION=rmf-office-poc-142
export GZ_SIM_RESOURCE_PATH="$maps/maps/office/models:$assets/models:$HOME/.gazebo/models"
QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 gz sim -g --render-engine-gui ogre
```
