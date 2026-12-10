# 재개 지점

## 현재 범위

Jazzy 바이너리와 공식 2.3.0 호스트 Office 헤드리스에서 Patrol과 Delivery 완료를 확인했다. 독립 프로젝트에 Git SHA pin, 에셋 manifest 및 설치·실행·검증 도구가 있다. 구체적인 운영 및 시각화 상태는 [VALIDATION.md](VALIDATION.md)를 확인한다.

## 다음 독립 검증

1. 브라우저에서 Dashboard 지도·두 로봇 및 작업 제출/완료를 시각적으로 확인한다. RMF Web API와 별도 워크스페이스 헤드리스 검증은 통과했다. 원격 생성, remote 설정, push는 사용자 승인 이후 진행한다.
2. 별도 Ubuntu 24.04/Jazzy 컴퓨터에서 APT, rosdep, pin, 18개 모델 다운로드, 빌드, headless 작업과 GUI/Web 결과를 같은 표에 추가한다.
3. Clinic과 Hotel에서 다층 그래프, 복수 fleet과 lift 검증부터 확장한다. 해당 데모 실행에 필요한 모델만 추가한다.

## 팀 프로젝트 재사용

협동3에서는 지도와 fleet 구성을 교체하고 Easy Full Control, ROS 2 Robot API, Mock Backend, RTX 5080의 Isaac Sim Backend 순서로 연동한다. Navigate/Stop/PerformAction과 Pick·Place의 결과, DDS 시각·namespace·TF, 공유 구역, 실패 복구를 별도로 검증한다. 협동4에서는 현장 SLAM 지도와 Nav2 navigation backend를 연결하고 localization 및 로봇 상태를 검증한다. 두 프로젝트에 공통으로 남는 ROS 2–RMF bridge 인터페이스는 구현과 검증 범위가 일치할 때 별도 라이브러리로 분리할 수 있다.
