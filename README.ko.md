# crossover-winegstreamer-loopfix

macOS용 CrossOver 26.3에서 게임 속 반복 영상이 한 번 루프하고 멈추는 문제를 고친 `winegstreamer.dll`입니다.

PUKEY GODDESS SHOT TRICK(Steam 4150720)을 Mac에서 하려다 만들었어요. 언리얼 엔진 5 게임인데 캐릭터 애니메이션을 반복 영상으로 재생해서, CrossOver에서는 팜 술의 대기 동작이 한 번 움직이고 멈춰버렸습니다. 영상이 아예 안 나오는 문제의 수정도 같이 들어 있어서, 이 파일 하나면 게임을 할 수 있어요.

영어판은 [README.md](README.md), 원인을 찾은 과정은 [docs/investigation.md](docs/investigation.md)에 있습니다.

CodeWeavers, 게임 개발사, MacGameFix와 관계없는 비공식 수정이에요. 사용은 본인 책임입니다.

## 고치는 것

- 영상이 안 나옴, 팜 술이 안 보임, 첫 잔에서 멈춤
- 반복 애니메이션이 한 번 루프 후 멈춤 (경고 화면, 인게임 팜 술)

못 고친 것: 일부 루프 지점에서 0.1초쯤 끊겨요. 배경음 옵션이 기본 곡으로 나오는 건 이 패치와 상관없어요. 패치 안 한 CrossOver에서도 똑같습니다.

## 필요한 것

CrossOver 26.3이어야 하고(다른 버전이면 설치 스크립트가 거부해요), 게임은 CrossOver 보틀 안의 Windows용 Steam에 설치되어 있어야 합니다. 체험판에서도 되고, 라이선스 쪽은 건드리지 않아요.

테스트는 MacBook Air 15형(M2, 2023, 8GB), macOS 27.0, CrossOver 26.3 체험판(Rosetta 빌드)에서만 했어요.

macOS 27에 macOS 28부터 Intel 기반 앱 지원이 끝난다는 안내가 있는데, 이 DLL도 CrossOver 기본 빌드처럼 Rosetta로 돌아가서 같은 영향을 받습니다.

## 설치

git이나 터미널을 몰라도 괜찮아요. 복사해서 붙여넣기만 하면 됩니다.

1. 이 페이지에서 초록색 Code 버튼을 누르고 Download ZIP을 선택하세요. 받은 파일을 열면 폴더로 풀려요(보통 다운로드 폴더에 `crossover-winegstreamer-loopfix-main`).
2. CrossOver를 완전히 종료하세요. 메뉴 막대에서 CrossOver를 누르고 CrossOver 종료를 선택하면 됩니다. 그 안의 Steam과 게임도 꺼져 있어야 해요.
3. 터미널을 여세요(Cmd+Space를 누르고 "터미널"을 입력한 뒤 Return).
4. `cd`와 띄어쓰기 한 칸을 입력하고, 압축을 푼 폴더를 터미널 창에 끌어다 놓은 다음 Return을 누르세요. 터미널이 그 폴더로 이동합니다.
5. 아래 줄을 붙여넣고 Return을 누르세요.

   ```
   bash scripts/install.sh
   ```

6. 마지막 줄에 `Done.`이 나오면 설치가 끝난 거예요. CrossOver를 켜고 게임을 실행하세요.

스크립트는 기존 `winegstreamer.dll`을 백업하고, 체크섬을 확인한 다음, 수정본을 CrossOver.app에 넣고 다시 서명합니다.

### 에러가 나오면

- `No such file or directory`: 터미널이 올바른 폴더에 있지 않아요. 4번을 다시 해 주세요.
- `CrossOver is running`: 아직 켜져 있는 게 있어요. CrossOver를 다시 종료하고, 그래도 같은 메시지가 나오면 Mac을 재시동한 뒤 다시 해 보세요.
- `built for CrossOver 26.3 only`: CrossOver 버전이 달라서 이 DLL을 쓸 수 없어요.
- `CrossOver.app not found`: CrossOver가 응용 프로그램 폴더(또는 홈 폴더 안의 응용 프로그램)에 있어야 해요.
- 그 밖의 에러: 이 레포에 이슈를 열고 터미널에 나온 내용을 전부 붙여넣어 주세요.

### 되돌리기와 업데이트

되돌리려면 2~4번을 한 뒤 `bash scripts/install.sh --uninstall`을 실행하거나, CrossOver를 다시 설치하면 돼요.

CrossOver를 업데이트하면 파일이 바뀌어서 다시 설치해야 합니다. 버전이 26.3 그대로일 때만요.

## 바뀌는 것

`CrossOver.app/Contents/SharedSupport/CrossOver/lib/wine/x86_64-windows/winegstreamer.dll` 파일 하나예요. CrossOver 26.3의 Wine 소스에 [패치](patches/0001-winegstreamer-fix-looping-video-on-macOS.patch)를 적용해서 다시 빌드했습니다. 앱 안의 파일이라 그 CrossOver의 모든 보틀에 적용돼요.

MacGameFix의 "Unreal Engine videos" 수정을 소스로 다시 구현한 부분: H.264 디코더가 macOS에서도 NV12를 내주고, D3D를 지원하지 않는다고 알리게 했어요.

여기서 찾아서 고친 부분: 루프(FLUSH) 때마다 H.264와 AAC 디코더를 새로 만들고, 그 직후 첫 샘플의 불연속 플래그를 뗍니다.

## 왜 멈췄나

루프 후에 macOS의 VideoToolbox 디코더가 다시 프레임을 내지 못했어요. 루프마다 디코더를 새로 만들게 했더니, 이번엔 새 디코더가 -12909 오류를 냈습니다. 루프 후 첫 샘플에 붙는 불연속 플래그 때문이었고, 데이터 자체는 첫 재생과 똑같았어요.

그래도 세 번째 재생에서 멈췄는데, Wine의 AAC 디코더가 flush를 무시해서(최신 Wine도 마찬가지) 이전 루프의 오디오 프레임 하나가 다음 루프로 새어 나왔기 때문이에요. 1.0027초짜리 클립에 1.024초 프레임이 섞였고, 매번 그다음 루프에서 게임이 재생을 포기했습니다.

## 직접 빌드하기

`scripts/build.sh`로 CrossOver 26.3 소스에서 1분 정도면 빌드됩니다. 코드는 배포본과 똑같고 PE 타임스탬프와 체크섬만 달라요. 자세한 건 [docs/building.md](docs/building.md)에 있습니다.

## 크레딧

[MacGameFix](https://github.com/MathiasKowoll/MacGameFix)에서 NV12와 D3D 수정을 가져왔어요. [pukey-crossover-video-fix](https://github.com/Litehubs/pukey-crossover-video-fix)는 CrossOver.app을 건드리지 않는 다른 방식의 수정이고, 여기엔 없는 D3DMetal 멈춤 우회도 들어 있습니다.

Claude(Anthropic)와 같이 원인을 찾았고, Mac에서 테스트하고 로그를 모으고 방향을 정한 건 제가 했어요.

## 라이선스

Wine과 같은 LGPL 2.1 이상([LICENSE](LICENSE))입니다. CrossOver는 CodeWeavers, Inc.의 상표예요.
