![vberAI · Godot MCP](docs/assets/godot-mcp.png)

<div align="center">

[简体中文](README.md) · [English](README.EN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · **한국어** · [Español](README.es.md) · [Português](README.pt.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [Tiếng Việt](README.vi.md)

</div>

# AI로 Godot 편집기 제어하기

**vberAI Godot MCP** 는 AI 도우미를 현재 편집 중인 프로젝트에 연결합니다. 씬 트리를 살펴보고 UI와 스크립트를 수정한 다음, 게임을 실행해 화면과 노드 속성으로 결과를 확인할 수 있습니다.

**Godot 4.5+**　·　**28개 분류 · 도구 88개 · 동작 559개**

[빠른 시작](#start)　/　[전체 도구 목록](docs/TOOLS.md)　/　[자주 묻는 질문](#faq)　/　[vberAI Studio ↗](https://www.vberai.com/zh-CN/studio)　/　[GitHub Issues ↗](https://github.com/DaxianLee/godot-mcp/issues)

> [!TIP]
> **모든 도구는 오프라인에서 작동합니다.** Godot의 GDScript로 작성되어 별도 빌드나 서버 실행이 필요 없습니다. vberAI 로고, **vberAI 열기** 버튼 또는 **Studio 체험** 카드를 누르면 브라우저에서 [vberAI Studio](https://www.vberai.com/zh-CN/studio)가 열립니다.

## 다른 vberAI MCP 플러그인

| GitHub 저장소 | 엔진 버전 | 설치 방법 |
| --- | --- | --- |
| [Cocos Creator 3.x ↗](https://github.com/DaxianLee/cocos-mcp-server) | 3.8+ | **Extension Manager**에서 **Import Extension Folder**를 선택하고 압축을 푼 폴더 중 `package.json`이 바로 들어 있는 폴더를 지정합니다. |
| [Cocos Creator 2.x ↗](https://github.com/DaxianLee/cocos2x-mcp-server) | 2.4.x | Creator를 닫고 압축을 푼 `cocos2x-mcp-server` 폴더를 프로젝트의 `packages/`에 복사한 다음 프로젝트를 다시 엽니다. |
| [Unity ↗](https://github.com/DaxianLee/unity-mcp-server) | 2022.3 LTS / Unity 6 | **Package Manager**에서 **+** 버튼을 누르고 **Add / Install package from tarball**을 선택한 다음 `.tgz` 파일을 압축 해제 없이 지정합니다. |

## vberAI Studio · 같은 로비를 고대 이집트에서 열대 섬으로

버튼 배치는 그대로 두고 테마를 바꿔 보세요. PSD나 Figma 디자인을 **vberAI Studio**로 가져와 AI로 배경과 아이콘, 버튼을 다시 그릴 수 있습니다.

| 원본 · 고대 이집트 | Studio 적용 · 열대 섬 |
| :---: | :---: |
| [![원본 · 고대 이집트](addons/godot_mcp/ui/lobby-original.webp)](https://www.vberai.com/zh-CN/studio) | [![Studio 적용 · 열대 섬](addons/godot_mcp/ui/lobby-tropical.webp)](https://www.vberai.com/zh-CN/studio) |

**[내 게임 UI로 vberAI Studio 체험하기 ↗](https://www.vberai.com/zh-CN/studio)**

1. **Studio에서 아트 제작**　레이어를 편집하고 배경을 제거한 뒤 새 배경과 아이콘을 내보내세요. 프레임 애니메이션, 음성, 효과음도 만들 수 있습니다.
2. **Godot에서 동작 확인**　에셋을 가져와 로비 씬의 텍스처를 교체하세요. Godot MCP로 노드, 리소스 참조와 버튼의 `pressed` 시그널 연결을 확인하세요.

> 방 참가와 방 만들기 버튼의 `pressed` 시그널이 어떤 메서드에 연결되어 있는지 확인하고 누락된 리소스 참조를 나열한 다음 로비 씬을 실행해 화면을 캡처해 줘.

[Cocos, Unity, Godot용 vberAI 도구 보기 ↗](https://vberai.com/)

<a id="start"></a>

## 빠른 시작

1. 프로젝트에 [`addons/godot_mcp`](addons/godot_mcp) 폴더를 복사한 뒤 `res://addons/godot_mcp/plugin.cfg` 파일을 확인하세요. 업데이트할 때는 플러그인을 비활성화한 다음 폴더 전체를 교체하세요.
2. 프로젝트 → 프로젝트 설정 → 플러그인에서 **vberAI Godot MCP Server** 항목을 활성화하세요. 오른쪽 vberAI MCP 패널의 **서버** 탭에서 **서버 시작** 버튼을 누르세요.
3. **빠른 설정** 탭에서 설치된 클라이언트를 찾아 **자동 구성** 버튼을 누르세요. 다시 연결한 후 아래 요청을 시도해 보세요.

> 현재 씬의 루트와 바로 아래 자식 노드, 각 노드에 연결된 스크립트를 보여 줘. 프로젝트는 수정하지 마.

기본 주소는 `http://127.0.0.1:2000/mcp` 입니다. 포트가 사용 중이면 다음 포트 10개를 차례대로 확인합니다. 패널에 표시된 실제 주소를 복사하세요.

기본적으로 패널을 열 때 vberAI에서 새 버전을 확인하고 새 버전이 있으면 패널 언어로 변경 내역을 요청합니다. 계정, 기기 ID, 프로젝트 내용은 전송하지 않습니다. 서버 탭에서 자동 확인을 끄거나 수동으로 확인할 수 있습니다. 다운로드 페이지는 클릭할 때만 열립니다. 오프라인에서도 로컬 MCP 서버를 시작하고 모든 도구를 사용할 수 있습니다. 자동 확인에 실패해도 알림 창이 뜨지 않습니다. 수동 확인에 실패하면 **다시 시도**를 누르거나 창을 닫으세요.

<p align="center">
  <img src="docs/assets/en-server.png" width="650" alt="vberAI · Godot MCP">
</p>

<details>
<summary>클라이언트 수동 설정</summary>

다음 클라이언트를 지원합니다. 설정 파일이 없으면 클라이언트에서 먼저 만드세요. 수동으로 설정할 때는 다른 서버 항목을 보존하고 알맞은 예시를 추가하세요. Claude, Codex, Gemini용 CLI 명령도 제공됩니다.

Cursor · Windsurf · Trae · VS Code · Kiro · Qoder · Codex · Devin

```json
{
  "mcpServers": {
    "godot-mcp": {
      "url": "http://127.0.0.1:2000/mcp"
    }
  }
}
```

**Codex · TOML**

```toml
[mcp_servers.godot-mcp]
url = "http://127.0.0.1:2000/mcp"
```

</details>

<details>
<summary>터미널에서 연결 확인</summary>

```sh
curl -sS http://127.0.0.1:2000/health

curl -sS http://127.0.0.1:2000/mcp \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"help_get","arguments":{"action":"index"}}}'
```

</details>

<details>
<summary>도구 및 연결 설정 화면 보기</summary>

<p align="center">
  <img src="docs/assets/en-tools.png" width="650" alt="도구 및 연결 설정 화면 보기">
</p>

<p align="center">
  <img src="docs/assets/en-config.png" width="650" alt="도구 및 연결 설정 화면 보기">
</p>

</details>

## 씬과 실행 화면에서 확인하기

| Godot | MCP |
| --- | --- |
| 현재 Control 아래에 제목, 시작 버튼, 설정 버튼이 있는 메뉴를 만들고 미리보기 이미지를 찍어 줘. | `builder_tree` · `composite_ui` · `scene_capture` |
| 깨진 노드 경로와 누락된 스크립트, 화면 밖으로 벗어난 컨트롤을 찾아 줘. | `validate_scene` · `refactor_deps` |
| 게임에서 ui_accept를 눌렀다 떼고 전후 화면을 비교한 뒤 게임을 종료해 줘. | `game_run` · `runtime_input` · `runtime_capture` |

`scene_run` 은 편집기 재생을 제어합니다. 실행 중인 게임을 살펴보려면 씬을 저장하고 아래 경로를 바꿔 `game_run` 에 전달하세요. 마치면 `stop` 을 호출하세요.

```json
{"action":"play","scene":"res://main.tscn","bridge":true}
```

## 로컬 접근과 데이터

서버는 `127.0.0.1` 에서만 수신하며 같은 컴퓨터의 프로그램이 접근할 수 있습니다. 신뢰하는 클라이언트만 연결하고 **도구 관리** 탭에서 불필요한 도구를 끄세요. 일부 편집 작업은 자동 저장되므로 일괄 수정 전에 백업하세요.

<a id="faq"></a>

## 자주 묻는 질문

**연결되지 않나요?** `/health` 가 `status: ok` 를 반환하는지 확인하고 포트와 `/mcp` 경로를 대조하세요. 도구가 보이지 않으면 목록을 새로 고치세요.

**캡처 화면이 비어 있나요?** 이미지 캡처에는 그래픽 환경이 필요합니다. 헤드리스 환경에서는 `scene_capture` 의 `json` 모드로 구조를 확인하세요.

## 함께 배워요

Aaron(李大仙)입니다. WeChat이나 이메일로 Godot에서 AI를 활용한 경험을 나눠 주세요.

[**Aaron@vberai.com**](mailto:Aaron@vberai.com) · [연락하기 탭 보기](docs/assets/en-contact.png)

<img src="addons/godot_mcp/ui/wechat.jpg" width="264" alt="WeChat · Aaron (李大仙)">

## 개발 및 라이선스

Godot 4.5.1 / 4.6.2 / 4.7.1 · macOS · [559개 동작 테스트 결과](tests/ACTION_REPORT.md) · [테스트 방법](tests/README.md)

vberAI와 LiDaxian이 유지 관리합니다. [비상업적 이용 라이선스](LICENSE)가 적용되며 상업적 이용에는 저작권자의 사전 서면 허가가 필요합니다.
