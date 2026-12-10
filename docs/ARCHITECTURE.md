# Office Demo 아키텍처

| 구성 요소 | 책임 및 Office 연결 |
| --- | --- |
| Dispatcher | `/task_api_requests`에서 요청을 받고 `/task_api_responses`로 응답한다. `/rmf_task/bid_notice`, `/rmf_task/bid_response`로 입찰을 중계하고 fleet에 dispatch한다 |
| Task Planner | 로봇 가용성, 예상 이동 시간과 배터리 모델을 사용해 fleet 내부의 후보 배정을 평가한다. Task Sequence가 이동과 설비 단계를 실행한다 |
| Fleet Adapter | Easy Full Control로 fleet과 로봇을 등록하고 작업을 분해한다. Navigation Graph에서 RMF 경로를 계획하고 Robot API를 통해 명령과 상태를 교환한다 |
| Fleet Manager와 Robot API | Office에서는 loopback REST 서버가 adapter의 상태 폴링과 주행·중단 명령을 받는다. `/robot_path_requests`로 Gazebo의 로봇 플러그인에 명령하고 `/robot_state`를 수신한다 |
| Traffic Schedule과 Negotiation | 참여 로봇의 예상 경로와 시간을 공유하고 경로 충돌에 대한 협상을 지원한다. 실제 장애물 감지와 바퀴 제어는 로봇의 navigation backend에서 수행한다 |
| Building Map과 Navigation Graph | 지도 서버는 이미지 및 층 정보를 제공한다. 그래프는 fleet이 사용할 waypoint, lane, 충전 위치 및 설비 접근 정보를 연결한다 |
| 시설 Adapter와 플러그인 | Door/Lift Supervisor는 공유 제어 요청을 조율한다. Gazebo 플러그인이 시설 동작을 표현한다. Dispenser/Ingestor는 작업의 반출·반입 요청과 결과를 교환한다 |
| Gazebo와 ROS–Gazebo Bridge | Gazebo는 물리와 모델 및 센서를 실행한다. 이 데모의 bridge는 Gazebo 시간을 ROS `/clock`으로 전달한다. RMF 로봇·시설 플러그인은 ROS 메시지에 직접 연결한다 |
| RViz2와 RMF Web | RViz2는 지도·그래프·fleet·schedule marker를 표시한다. Web은 서버·Dashboard·trajectory 연결을 통해 지도, 작업과 로봇 상태를 제공한다 |

```mermaid
sequenceDiagram
    participant User as Task CLI
    participant D as Dispatcher
    participant F as Fleet Adapter
    participant S as Traffic Schedule
    participant M as Fleet Manager
    participant G as Gazebo model
    User->>D: Task API request
    D-->>User: Accepted with task ID
    D->>F: Bid notice
    F-->>D: Robot and cost
    D->>F: Dispatch award
    F->>S: Publish itinerary and negotiate when needed
    F->>M: REST navigation command
    M->>G: ROS robot path
    G-->>M: ROS robot state
    M-->>F: REST state update
    F-->>User: Task state via WebSocket receiver
```

Office의 관측 지점은 `/clock`, `/robot_state`, `/fleet_states`, 작업 API 응답, 설정된 `server_uri`의 `task_state_update` 이벤트다. ROS 또는 Gazebo 그래프에 이름이 존재하는 것과 실제 데이터가 공급되는 것은 별도로 확인한다. 실제 로봇 연동에서 Gazebo 플러그인 경계를 로봇 자체 제어 API로 교체한다. [공식 기술 문서](https://osrf.github.io/ros2multirobotbook/), [공식 데모 소스](https://github.com/open-rmf/rmf_demos/tree/2.3.0)
