# Fleet Adapter

Office Python adapter는 fleet 이름, 로봇 목록, 위치 참조, 물리 특성과 배터리, 충전 지점 및 nav graph를 읽는다. Easy Full Control의 fleet 및 robot 구성으로 등록하고, ROS 측 fleet 상태와 명령 수락을 Fleet Manager의 로컬 REST API에 연결한다. 초기 등록에는 유효한 map 이름과 pose, 배터리, 로봇별 설정이 필요하다. RMF map 좌표와 로봇의 map 좌표가 다르면 독립 기준점으로 변환 및 오차를 확인한다.

- **Easy Full Control**은 `RobotCallbacks`로 Navigate, Stop 및 action executor를 연결한다. `RobotState`와 업데이트 핸들은 pose, 시간, 배터리와 현재 활동을 RMF에 반영한다.
- **Full Control**은 RMF 경로·목표·정지에 대한 fleet 제어를 제공하는 통합 방식이다. Easy Full Control은 해당 통합의 Python/C++ 개발을 단순화하는 API다.
- **Traffic Light** 통합은 자체 계획을 수행하는 fleet에 진입·정지 제어와 일정 조율을 적용하는 방식이다. 지원되는 API와 제어 보장 수준은 실제 통합의 Jazzy 버전에서 확인한다.
- **Custom action**은 fleet의 지원 카테고리와 결과 의미를 정한 다음 `PerformAction`으로 실행한다. Navigate는 목표와 수락·완료, Stop은 현재 활동 취소 및 정지, action은 실행 결과와 오류를 각각 연동한다.

이 저장소는 공식 Office Adapter와 Manager를 실행한다. 다른 프로젝트에서 Robot API, navigation backend와 지도 구성을 교체할 때 명령 ID·취소·재시도·오류를 독립 검증한다. [Fleet Adapter 튜토리얼](https://osrf.github.io/ros2multirobotbook/integration_fleets_adapter_tutorial.html), [Fleet Adapter Template](https://github.com/open-rmf/fleet_adapter_template), [PerformAction 튜토리얼](https://osrf.github.io/ros2multirobotbook/integration_fleets_action_tutorial.html)
