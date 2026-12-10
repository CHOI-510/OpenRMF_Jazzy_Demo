# Office 에셋

Office 월드는 Traffic Editor의 `rmf_demos_maps/maps/office/office.building.yaml`에서 생성된다. `building_map_generator gazebo`는 월드와 `building_L1` 모델을 만들고, `nav`는 fleet의 navigation graph를 만든다. 공식 런처는 월드의 로컬 `models/`, 설치된 `rmf_demos_assets/models/`와 `$HOME/.gazebo/models`를 Gazebo 프로세스의 `GZ_SIM_RESOURCE_PATH`에 전달한다. [2.3.0 지도 CMake](https://github.com/open-rmf/rmf_demos/blob/2.3.0/rmf_demos_maps/CMakeLists.txt)

| 종류 | 모델 |
| --- | --- |
| Fuel · OpenRobotics | AdjTable, BigCubicle, CoffeeTable, Coke, ConfTable, Drawer, Fridge, MetalCabinet, MetalCabinetYellow, MiR100, OfficeChairBlack, OfficeChairBlue, OfficeChairGrey, RecTable, SmallCubicle, SquareShelf, TrashBin, WhiteCabinet |
| 번들 설비 | `rmf_demos_assets/models/TeleportDispenser`, `rmf_demos_assets/models/TeleportIngestor` |
| 번들 로봇 | `rmf_demos_assets/models/TinyRobot`, 두 로봇 인스턴스가 같은 모델을 사용 |

별도 터미널에서 `./scripts/download_assets.sh`를 실행하거나 공식 다운로더를 직접 사용한다.

```bash
source /opt/ros/jazzy/setup.bash
demo_src=".workspace/src/rmf_demos"
ros2 run rmf_building_map_tools building_map_model_downloader \
  "$demo_src/rmf_demos_maps/maps/office/office.building.yaml" \
  -i "$demo_src/rmf_demos_assets/models" -e "$HOME/.gazebo/models"
./scripts/verify_assets.sh
./scripts/verify_assets.sh --installed
```

Pit Crew의 `~/.pit_crew/model_cache.json`은 카탈로그이며 압축을 푼 모델은 `~/.gazebo/models`에 있다. `~/.gz/fuel`은 Gazebo Fuel Tools의 별도 캐시다. HTTP로 다운로드하는 현재 절차는 그 별도 캐시 없이 동작한다. Fuel 홈페이지의 HTTP 404는 HTTPS 연결이 이루어졌다는 신호다. 실제 카탈로그 조회는 `/1.0/models?page=1&per_page=1`로 확인한다. 호스트에서 성공하고 Codex 샌드박스에서 DNS나 소켓이 실패하면 실행 환경을 먼저 확인한다.

검사는 각 `model.config`와 지정된 SDF, 월드 include, 중첩 `model://` 참조, SDF 텍스처, OBJ/MTL과 COLLADA 이미지 경로를 확인한다. 파일 검사 후 `gz model --list` 및 설비 메시지로 실제 로딩을 확인한다. 다운로더가 남긴 `Synced SDF names`는 다운로드 파일 내 이름 동기화이며, 이 Office 검사에서 확인한 모델은 해당 경고 이후 경로가 해석됐다.

`-i` 없이 다운로드할 때 두 Teleport 모델이 Fuel에서 검색되지 않을 수 있다. 번들 경로로 검증하고 Fuel 재다운로드를 반복하지 않는다. 다른 PC에서는 pin과 [Office manifest](../demos/office/assets.yaml)를 그대로 사용한다. 현재 다운로더는 Fuel의 tip을 사용하므로 외부 모델의 바이트 수준 revision은 고정되지 않는다. 각 모델의 다운로드된 라이선스는 재배포 시 유지해야 한다. [외부 라이선스](../THIRD_PARTY_NOTICES.md)
