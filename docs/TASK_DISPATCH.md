# Task Dispatch

Dispatcher가 요청을 받으면 작업 ID와 수락 응답을 반환하고, 참여 fleet이 비용과 후보 로봇을 제출한다. 수락·입찰·로봇 배정·작업 실행·완료는 각각 확인한다. 공식 CLI의 수락 응답은 전체 성공을 의미하지 않는다.

```bash
./scripts/dispatch_task.sh office patrol --rounds 1
./scripts/dispatch_task.sh office delivery
./scripts/validate.sh office
```

Office Patrol은 `coe → lounge`를 방문한다. Delivery는 pantry의 `coke_dispenser`에서 반출하고 `hardware_2`의 `coke_ingestor`에서 반입한다. 자동 검증은 별도 Office 실행에서 WebSocket으로 작업의 `assigned_to`와 `completed`를 보고, ROS `/fleet_states`에서 이동을 증명한다. Delivery는 설비 결과도 확인한다. 기존 실행에서 취소가 필요하면 동일 도메인·overlay에서 `ros2 run rmf_demos_tasks cancel_task --help`로 버전의 인자를 확인하고 확정된 작업 ID를 대상으로 한다.

Compose Task는 여러 단계 액션을 순서대로 묶고, `PerformAction`은 fleet에 등록한 추가 동작을 실행한다. 이번 구현은 공식 Office의 Patrol과 Delivery를 사용한다.

다른 데모는 해당 지도의 Fuel 모델을 준비한 뒤 공식 실행 인자를 확인한다. 다음은 공식 README의 patrol 예시에서 횟수를 한 번으로 줄인 명령이다. [공식 예시](https://github.com/open-rmf/rmf_demos/tree/2.3.0)

| 데모 | 실행 명령 | 같은 overlay와 도메인의 작업 명령 |
| --- | --- | --- |
| Clinic | `./scripts/run_demo.sh clinic --headless` | `ros2 run rmf_demos_tasks dispatch_patrol -p L1_left_nurse_center L2_right_nurse_center -n 1 --use_sim_time` |
| Hotel | `./scripts/run_demo.sh hotel --headless` | `ros2 run rmf_demos_tasks dispatch_patrol -p restaurant L3_master_suite -n 1 --use_sim_time` |
| Airport Terminal | `./scripts/run_demo.sh airport --headless` | `ros2 run rmf_demos_tasks dispatch_patrol -p s07 n12 -n 1 --use_sim_time` |
| Campus | `./scripts/run_demo.sh campus --headless` | `ros2 run rmf_demos_tasks dispatch_patrol -p room_5 campus_4 -n 1 --use_sim_time` |
| Triple-H | `./scripts/run_demo.sh triple-h --headless` | `ros2 run rmf_demos_tasks dispatch_patrol -p L3_room1 L3_room1 -n 1 --use_sim_time` |
| Battle Royale | `./scripts/run_demo.sh battle-royale --headless` | 동작 시나리오는 upstream README와 해당 launch를 참조 |

Campus의 특정 소켓 브리지 사용에는 별도 의존성이 필요할 수 있다. 위 예시의 실행과 추가 데모 에셋 확보는 [검증표](VALIDATION.md)의 별도 항목이다.

## 두 로봇 교통 검증

새 Office 실행에서 동일한 overlay 및 테스트 도메인을 적용한다. 두 명령을 서로 다른 터미널에 거의 동시에 제출한다. `-F`와 `-R`은 로봇을 직접 지정하므로 위의 일반 dispatch 입찰 시험과 구분해 기록한다.

```bash
# Terminal 1
ros2 run rmf_demos_tasks dispatch_patrol -F tinyRobot -R tinyRobot1 \
  -p coe lounge -n 1 --use_sim_time
# Terminal 2
ros2 run rmf_demos_tasks dispatch_patrol -F tinyRobot -R tinyRobot2 \
  -p lounge coe -n 1 --use_sim_time
# 둘 중 어느 작업도 시작하기 전에 모니터링 터미널 실행
ros2 topic echo /rmf_traffic/negotiation_conclusion
```

Schedule 로그의 협상 참여자와 결과, 두 작업 ID의 상태 및 두 로봇의 좌표를 대조한다.
