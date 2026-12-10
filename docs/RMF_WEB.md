# RMF Web

공식 Jazzy 컨테이너 방식으로 Office의 APT/Python 환경과 Web 빌드 도구를 분리한다. API는 설정 파일을 통해 loopback 18080에 바인드한다. 기존 호스트 서비스가 사용하는 8000은 그대로 둔다. Dashboard는 3000, schedule trajectory WebSocket은 8006을 사용한다. API와 Office에서 동일한 도메인과 RMW를 선택한다. 호스트와 API 양쪽에 Cyclone DDS를 적용한 구성에서 지도와 작업 데이터가 확인됐다. 호스트에 `ros-jazzy-rmw-cyclonedds-cpp`가 없으면 이 Web 구성에 한해 APT로 설치한다. [RMF Web 공식 가이드](https://open-rmf.github.io/rmf-web/), [공식 설정 방식](https://github.com/open-rmf/rmf-web/blob/jazzy/packages/api-server/README.md)

```bash
# Terminal 1
docker run --rm --network host \
  -v "$PWD/config/rmf_web_local.py:/tmp/rmf_web_local.py:ro" \
  -e RMF_API_SERVER_CONFIG=/tmp/rmf_web_local.py -e RMF_SERVER_USE_SIM_TIME=true \
  -e ROS_DOMAIN_ID=68 -e RMW_IMPLEMENTATION=rmw_cyclonedds_cpp \
  -e ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST \
  ghcr.io/open-rmf/rmf-web/api-server:jazzy-nightly

# Terminal 2
docker run --rm --network host \
  -e RMF_SERVER_URL=http://127.0.0.1:18080 \
  -e TRAJECTORY_SERVER_URL=ws://127.0.0.1:8006 \
  ghcr.io/open-rmf/rmf-web/demo-dashboard:jazzy-nightly

# Terminal 3
RMW_IMPLEMENTATION=rmw_cyclonedds_cpp ./scripts/run_demo.sh office --headless \
  --server-uri ws://127.0.0.1:18080/_internal
```

Dashboard는 `http://127.0.0.1:3000`, API 명세는 `http://127.0.0.1:18080/openapi.json`이다. 테스트용 인증은 공식 데모의 방식에 따른다. 지도, 두 로봇, 실시간 이동을 확인한 뒤 Dashboard에서 patrol 작업을 만들어 동일한 ID의 완료를 확인한다. 자동 헤드리스 검증은 별도의 상태 수신기를 사용하므로 이 Web 실행과 동시에 같은 Office 인스턴스를 띄울 필요가 없다.

Jazzy nightly는 갱신되는 태그다. 확인한 이미지 digest는 API `sha256:0b8c2aaca9f24254e6cf7c0d665f62b568bc7f46fd95fb7b822cad1a2b4c31c2`, Dashboard `sha256:10f403c9c9c79a88482edbc43deb937a98d368f97c14bad8e618e755086efbaa`다. API로 L1 지도와 두 로봇 상태를 받았고, API가 제출한 Patrol은 5.109 m 이동 후 완료됐다. Dashboard HTML은 200을 반환했다. 브라우저 연결 도구가 없어서 화면과 클릭 흐름은 미검증이다. 결과와 미검증 범위는 [VALIDATION.md](VALIDATION.md)에 있다.
