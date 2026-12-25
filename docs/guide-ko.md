# Boreal 사용 설명서

[English](guide.md) | [Deutsch](guide-de.md) | [Español](guide-es.md) | [Français](guide-fr.md) | [Italiano](guide-it.md) | [Polski](guide-pl.md) | [Português](guide-pt.md) | [Türkçe](guide-tr.md)<br>
[Русский](guide-ru.md) | [Українська](guide-uk.md) | [Հայերեն](guide-hy.md) | [हिन्दी](guide-hi.md) | [简体中文](guide-zh-Hans.md) | [繁體中文](guide-zh-Hant.md) | [日本語](guide-ja.md) | <strong>한국어</strong>

## 모니터링 시작하기

1. [최신 릴리스](https://github.com/NeverStock/Boreal/releases/latest)에서 DMG와 해당 SHA-256 파일을 다운로드하세요. 열기 전에 [디스크 이미지를 검증](../SECURITY.md)하세요. 이 실험용 빌드는 Developer ID 서명과 Apple 공증을 받지 않았습니다. Gatekeeper를 켜 두세요. 출처를 신뢰할 수 없거나 체크섬이 일치하지 않거나 macOS가 악성 소프트웨어 또는 파일 손상을 경고하면 중단하세요.

   Boreal 2.30 파일 두 개를 모두 다운로드 폴더에 저장하세요. 터미널에서 다음 명령을 실행한 뒤 결과에 `Boreal-2.30.dmg: OK`가 표시되는지 확인하세요.

   ```sh
   cd ~/Downloads && shasum -a 256 -c Boreal-2.30.dmg.sha256
   ```

2. macOS 13 이상에서 DMG를 열고 <strong>Boreal Installer</strong> 아이콘을 이중 클릭하세요. 설치 프로그램은 macOS 언어를 따릅니다. 지구본을 클릭하면 언어를 바꿀 수 있습니다. <strong>모니터링</strong> → <strong>Boreal 설치</strong> → <strong>Boreal 열기</strong> 순서로 선택하세요. 관리자 권한 없이 `~/Applications` 폴더에 Boreal이 설치됩니다. 냉각은 계속 macOS가 관리합니다. 설치 프로그램을 종료하고 디스크 이미지를 추출하세요.

메뉴 막대의 아이콘을 클릭하세요. 그래프는 지난 1분간의 CPU 및 GPU 온도를 보여 줍니다. 지원되는 Apple Silicon 탑재 Mac에서 <strong>SoC 전력</strong> 항목은 칩의 현재 소비 전력을 와트 단위로 추정합니다. Mac 전체의 전력 소비량이나 배터리 소모 속도는 측정하지 않습니다.

<strong>0 RPM</strong>은 팬이 멈춘 상태를 뜻합니다. 대시는 측정값이 없다는 뜻입니다. 팬이 없는 Mac에서는 이 부분이 표시되지 않습니다. [센서 지원 범위](../COMPATIBILITY.md#reading-the-display)를 확인하세요.

## 메뉴 막대 사용자화하기

톱니바퀴를 클릭하거나 <strong>⌘,</strong> 키를 눌러 <strong>설정</strong> 화면을 여세요. <strong>언어</strong> 항목에서 <strong>시스템 설정</strong> 또는 원하는 언어를 고르세요. <strong>메뉴 막대</strong> 항목에서 표시 방식을 선택하세요.

- <strong>아이콘 및 수치</strong> — 아이콘과 실시간 측정값을 표시합니다. 칩 전력이 표시되는 경우 따로 가릴 수 있습니다.
- <strong>아이콘만</strong> — 아이콘만 남기고 숫자는 가립니다.
- <strong>모두 가리기</strong> — 메뉴 막대에서 항목을 제거합니다. 윈도우를 다시 보려면 응용 프로그램 폴더에서 Boreal을 여세요.

macOS가 냉각을 관리할 때도 가장 빠른 팬의 회전 속도에 따라 아이콘이 회전합니다. 어느 센서에서도 0보다 큰 속도가 측정되지 않으면 멈춥니다. 아이콘이 가려지거나 디스플레이가 잠자기 상태이거나 동작 줄이기가 켜져 있으면 애니메이션이 일시 정지됩니다. macOS가 팬 제어를 다시 맡았는지 확인할 수 없으면 경고가 우선 표시됩니다.

마지막 윈도우를 닫으면 윈도우 프로세스가 종료됩니다. 모니터링은 계속됩니다. Boreal을 종료하려면 <strong>⌘Q</strong> 키를 누르세요.

## Mac에서 스로틀링이 발생하고 있나요?

그래프 아래의 <strong>스로틀링</strong> 항목을 클릭하세요. macOS의 열 상태, CPU 속도와 스케줄링 제한, GPU의 열로 인한 제한 중 확인 가능한 정보가 표시됩니다.

| 상태 | 의미 |
| --- | --- |
| <strong>감지되지 않음</strong> | 현재 징후가 없습니다. 짧은 성능 저하나 단일 코어의 제한은 감지되지 않을 수 있습니다. |
| <strong>측정 중…</strong> | Boreal이 비교에 사용할 성능 기준을 측정하고 있습니다. |
| <strong>작동 중</strong> | macOS가 성능에 영향을 주는 심각하거나 위험한 수준의 열 부하를 보고했습니다. |
| <strong>작동 중 (GPU)</strong> | GPU 온도 제어기가 성능 상한을 보고했습니다. |
| <strong>성능 저하</strong> | 부하가 높을 때 사용량이 많은 동일한 코어 클러스터가 반복해서 낮은 성능 단계로 동작합니다. |
| <strong>가능성 있음 (CPU)</strong> | 열 부하가 커질 때 성능이 떨어졌거나 CPU 온도가 높은 상태에서 성능 저하가 지속됩니다. 추정 결과입니다. |
| <strong>CPU 제한 확인됨</strong> | macOS가 보고한 CPU 속도 또는 스케줄링 상한이 100% 미만입니다. 전원 관리로도 이런 제한이 생길 수 있습니다. |
| <strong>데이터 없음</strong> | 측정값을 가져올 수 없습니다. |

`Mac17,9` 모델의 <strong>부하 시 CPU</strong> 기능은 실험 단계입니다. 부하가 걸리면 약 4초마다, 온도가 높으면 약 2초마다 확인합니다. 부하가 낮으면 확인을 일시 정지합니다. 초록색은 징후 없음, 노란색은 성능 저하, 주황색은 스로틀링 가능성, 빨간색은 제한 확인을 뜻합니다. 요약에는 시스템 열 상태와 GPU 제한이 우선 표시됩니다. 세부 정보에 <strong>CPU 제한 신호</strong> 표시만 있다고 해서 성능 저하가 확인된 것은 아닙니다.

검증된 팬 제어 프로파일이 있는 Mac에서 온도가 낮으면 그래프가 약 2초마다 두 번의 측정값을 함께 표시할 수 있습니다. 제어와 진단은 매 주기 계속됩니다. 부하 증가, 경고 및 제어 변경은 즉시 반영됩니다. 모니터링 전용 설치에서는 평소 갱신 주기가 유지됩니다.

추가 CPU 검사는 윈도우가 보일 때만 실행됩니다. 온도가 높다는 이유만으로 스로틀링이 표시되지는 않습니다. [신호와 감지 범위](../COMPATIBILITY.md#throttling-signals)를 확인하세요.

## 실험용 팬 제어

<strong>모니터링 및 팬 제어</strong> 기능은 모델 식별자가 `Mac17,9`인 M5 Pro 탑재 MacBook Pro에서 네이티브 arm64 모드로 실행할 때만 사용할 수 있습니다. 별도 설치와 관리자 승인이 필요합니다. 먼저 [설정 및 복구 안내](../CONTROL.md)를 읽으세요. 일반적인 사용과 호환성 보고에는 <strong>모니터링</strong> 모드를 선택하세요.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/guides/ko-dark.png">
    <img src="../images/guides/ko-light.png" width="480" alt="모의 데이터로 표시한 팬 제어 예시. 시작 온도 85 °C, 미리 냉각, 77 °C에서 macOS로 복귀">
  </picture>
</p>

<strong>자동 냉각</strong> 기능을 켜고 <strong>시작 온도</strong> 항목에서 75, 80, 85 °C 중 하나를 선택하세요. 자동 복귀가 켜져 있으면 온도가 복귀 온도 이하로 10초간 유지될 때 macOS가 제어를 넘겨받습니다. 부하가 다시 증가하면 확인에 최대 3초가 더 걸릴 수 있습니다. 자동 복귀가 꺼져 있으면 온도가 내려가도 제어가 유지됩니다. 직접 제어를 넘기려면 <strong>자동 냉각</strong> 기능을 끄고 macOS가 팬을 제어하는지 확인하세요.

<strong>macOS로 복귀</strong> 옆 스위치로 자동 복귀를 켜거나 끕니다. 온도를 클릭하고 정수를 입력하세요. <strong>Return</strong> 키를 누르거나 다른 항목으로 이동하면 저장됩니다. <strong>Esc</strong> 키로 취소할 수 있습니다. 잘못된 값을 입력하면 이전 값으로 돌아갑니다. 시작 온도가 85 °C이면 55–84 °C 범위에서 1 °C 단위로 선택할 수 있습니다. 시작 온도를 바꿔도 두 온도의 차이는 유지됩니다.

[팬 곡선](../images/guides/ko-curve.png)은 CPU와 GPU 중 더 높은 온도를 기준으로 합니다. 예를 들어 시작 온도가 85 °C이고 복귀 온도가 77 °C일 때 칩 전력이 3초 동안 35 W 이상을 유지하면 <strong>미리</strong> 모드에서 78 °C부터 냉각을 시작할 수 있습니다.

곡선은 팬의 반응을 조절합니다. 칩 출고 시 설정된 온도 제한은 그대로 유지됩니다. 실제 최고 온도는 부하와 냉각 성능에 따라 달라집니다. [3분간 진행한 M5 Pro 테스트](benchmark.md)에서 온도, 성능 및 팬 속도를 비교하세요.

## 업데이트 확인하기

2.30 버전부터 Boreal은 실행 중에 하루 한 번 GitHub의 안정 버전을 확인합니다. 자동 확인을 중지하려면 설정에서 <strong>매일 업데이트 확인</strong> 옵션을 끄세요. 직접 확인하려면 설정에서 <strong>업데이트 확인…</strong> 명령을 선택하거나 메뉴 막대 아이콘을 마우스 오른쪽 버튼으로 클릭해 같은 명령을 선택하세요. 2.29 이하 버전을 사용 중이라면 한 번만 [설치 프로그램을 직접 다운로드](https://github.com/NeverStock/Boreal/releases/latest)하세요.

1. 버전, 파일 크기와 GitHub 릴리스 언어로 작성된 변경 사항을 확인하세요. 연기하려면 <strong>나중에</strong> 버튼을, 자세히 보려면 <strong>GitHub에서 보기</strong> 버튼을 선택하세요.
2. <strong>다운로드</strong> 버튼을 클릭하세요. Boreal이 DMG 크기와 SHA-256을 GitHub 릴리스 정보와 대조합니다. 일치하면 파일 무결성을 확인할 수 있지만 배포자의 신원까지 확인되지는 않습니다. [보안 안내](../SECURITY.md#release-checks)를 읽으세요.
3. 빌드를 신뢰한다면 <strong>설치 프로그램 열기</strong> 버튼을 클릭하세요. Boreal이 이미지를 다시 검증한 뒤 macOS에 설치 프로그램을 열도록 요청합니다. Gatekeeper는 켜 두세요. 악성 소프트웨어나 손상 경고가 나타나면 중단하세요.
4. 팬 제어 사용자는 먼저 [보호된 설치의 업데이트 절차](../CONTROL.md#set-up-from-the-disk-image)를 따르고 macOS가 팬을 제어하는지 확인하세요. <strong>⌘Q</strong> 키로 Boreal을 종료한 뒤 <strong>Boreal 업데이트</strong> 항목을 선택하세요. 보호된 파일을 교체하려면 관리자 승인이 필요합니다. 앱을 다시 열고 설치 프로그램을 종료한 뒤 디스크 이미지를 추출하세요.

## 업데이트, 이전 버전 복원 및 제거

신뢰할 수 있는 DMG를 보관하세요. 다음 단계는 `~/Applications` 폴더에 설치한 <strong>모니터링</strong> 모드에 적용됩니다. 보호된 설치의 경우 [시스템 복구 안내](../CONTROL.md)를 따르세요.

- Boreal을 종료하고 [새 이미지를 검증](../SECURITY.md)한 뒤 <strong>Boreal Installer</strong> 앱을 열고 <strong>Boreal 업데이트</strong> 항목을 선택하세요. 이전 버전은 `~/Applications/.Boreal.previous` 경로에 저장됩니다. 다음 업데이트 전에 다른 곳으로 옮기세요.
- Boreal을 종료하고 설치 프로그램에서 <strong>동작</strong> → <strong>업데이트 되돌리기</strong> 순서로 선택하세요. 현재 버전이 백업으로 저장됩니다.
- <strong>로그인 시 열기</strong> 옵션을 끄고 Boreal을 종료한 뒤 <strong>동작</strong> → <strong>Boreal 제거…</strong> 순서로 선택하세요. 환경설정과 백업은 유지됩니다.

## 호환성 보고서 보내기

[Issues → New issue → Mac compatibility report](https://github.com/NeverStock/Boreal/issues/new?template=01-mac-compatibility.yml) 항목을 선택하세요. 팬이 없는 Mac과 Intel 기반 Mac의 보고서가 특히 유용합니다. [보고 방법](../COMPATIBILITY.md#share-a-result)을 따르고 일련번호, 사용자 이름 및 기타 개인정보는 제외하세요.

[Boreal 홈으로](../README.md) | [릴리스 노트](../CHANGELOG.md) | [보안 문제 신고](../SECURITY.md#reporting)
