![vberAI · Godot MCP](docs/assets/godot-mcp.png)

<div align="center">

[简体中文](README.md) · [English](README.EN.md) · **繁體中文** · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · [Português](README.pt.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [Tiếng Việt](README.vi.md)

</div>

# 用 AI 操作 Godot 編輯器

**vberAI Godot MCP** 讓 AI 助手直接讀取目前的場景樹、建立介面、修改腳本，再執行遊戲並擷取畫面，讓你在編輯器裡核對結果。

**Godot 4.5+**　·　**28 個分類 · 88 個工具 · 559 個動作**

[快速開始](#start)　/　[完整工具表](docs/TOOLS.md)　/　[常見問題](#faq)　/　[vberAI Studio ↗](https://www.vberai.com/zh-CN/studio)　/　[GitHub Issues ↗](https://github.com/DaxianLee/godot-mcp/issues)

> [!TIP]
> **所有工具都能離線執行。** 點選 vberAI 標誌、「開啟 vberAI」或「體驗 Studio」卡片，即可在瀏覽器開啟 [vberAI Studio](https://www.vberai.com/zh-CN/studio)。

## 其他 vberAI MCP 外掛程式

| GitHub 儲存庫 | 引擎版本 | 安裝方式 |
| --- | --- | --- |
| [Cocos Creator 3.x ↗](https://github.com/DaxianLee/cocos-mcp-server) | 3.8+ | 在 **擴充功能 → 擴充功能管理器** 選擇 **匯入擴充功能資料夾**，選取解壓縮後直接包含 `package.json` 的目錄。 |
| [Cocos Creator 2.x ↗](https://github.com/DaxianLee/cocos2x-mcp-server) | 2.4.x | 關閉 Creator，將安裝包中的 `cocos2x-mcp-server` 資料夾複製到專案的 `packages/`，再重新開啟專案。 |
| [Unity ↗](https://github.com/DaxianLee/unity-mcp-server) | 2022.3 LTS / Unity 6 | 在 **Package Manager → +** 選擇 **Add / Install package from tarball**，直接選取 `.tgz` 檔案，無須解壓縮。 |

## vberAI Studio · 同一座遊戲大廳，從古埃及到熱帶海島

想換主題又不想重排按鈕？將 PSD 或 Figma 設計稿匯入 **vberAI Studio**，用 AI 重繪背景、圖示與按鈕。看看下方兩版大廳中「加入房間」與「建立房間」的位置。

| 原版 · 古埃及 | Studio 換膚 · 熱帶海島 |
| :---: | :---: |
| [![原版 · 古埃及](addons/godot_mcp/ui/lobby-original.webp)](https://www.vberai.com/zh-CN/studio) | [![Studio 換膚 · 熱帶海島](addons/godot_mcp/ui/lobby-tropical.webp)](https://www.vberai.com/zh-CN/studio) |

**[用自己的遊戲介面試試 vberAI Studio ↗](https://www.vberai.com/zh-CN/studio)**

1. **在 Studio 製作美術**　逐層編輯、去背與換膚，匯出新的背景與圖示。也能製作逐格動畫、配音和音效。
2. **在 Godot 驗證互動**　匯入素材並替換大廳場景的紋理，請 Godot MCP 檢查節點、資源參照與按鈕的 `pressed` 訊號連線。

> 檢查「加入房間」和「建立房間」按鈕的 `pressed` 訊號各自連到哪個方法，列出缺失的資源參照，再執行大廳場景並擷取畫面。

[探索 vberAI 的 Cocos、Unity 與 Godot 工具 ↗](https://vberai.com/)

<a id="start"></a>

## 快速開始

1. 將 [`addons/godot_mcp`](addons/godot_mcp) 複製到專案，確認 `res://addons/godot_mcp/plugin.cfg` 存在。升級時先停用外掛，再替換整個資料夾。
2. 在「專案 → 專案設定 → 外掛」啟用 **vberAI Godot MCP Server**。在右側的 vberAI MCP 面板選擇 **伺服器**，按下 **啟動伺服器**。
3. 開啟 **一鍵設定**，找到已安裝的用戶端並按 **自動設定**。重新連線後，先試試以下指令。

> 請列出目前場景的根節點、直接子節點和各節點掛載的腳本，不要修改專案。

預設位址為 `http://127.0.0.1:2000/mcp`。連接埠被占用時會依序嘗試接下來的 10 個連接埠。請複製面板顯示的實際位址。

預設在開啟面板時向 vberAI 查詢版本，有新版時依面板語言取得更新日誌。外掛不傳送帳號、裝置識別碼或專案內容。在伺服器頁籤可關閉自動檢查或手動檢查更新。下載頁僅在點擊後開啟。離線或更新伺服器無法連線時，仍可啟動本機 MCP 並使用所有工具。自動檢查失敗時不會彈出視窗，手動檢查失敗時可點選「重試」或關閉視窗。

<p align="center">
  <img src="docs/assets/zh-server.png" width="650" alt="vberAI · Godot MCP">
</p>

<details>
<summary>手動設定用戶端</summary>

下列用戶端可在面板中設定。若尚未建立設定檔，請先在用戶端中建立，或合併適用的範例並保留原本的服務。手動設定頁也提供 Claude、Codex 和 Gemini 的終端機指令。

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
<summary>用終端機測試連線</summary>

```sh
curl -sS http://127.0.0.1:2000/health

curl -sS http://127.0.0.1:2000/mcp \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"help_get","arguments":{"action":"index"}}}'
```

</details>

<details>
<summary>查看工具管理與一鍵設定面板</summary>

<p align="center">
  <img src="docs/assets/zh-tools.png" width="650" alt="查看工具管理與一鍵設定面板">
</p>

<p align="center">
  <img src="docs/assets/zh-config.png" width="650" alt="查看工具管理與一鍵設定面板">
</p>

</details>

## 從場景到遊戲畫面

| Godot | MCP |
| --- | --- |
| 在目前的 Control 下建立有標題、開始和設定按鈕的選單，然後擷取預覽圖。 | `builder_tree` · `composite_ui` · `scene_capture` |
| 檢查失效的節點路徑、遺失的腳本與超出可視範圍的控制項。 | `validate_scene` · `refactor_deps` |
| 執行遊戲，模擬按下並放開 ui_accept，比對前後畫面，再停止遊戲。 | `game_run` · `runtime_input` · `runtime_capture` |

`scene_run` 控制編輯器播放。若要查看執行中的遊戲，請先儲存場景，將下方路徑換成你的場景並傳給 `game_run`，完成後呼叫 `stop`。

```json
{"action":"play","scene":"res://main.tscn","bridge":true}
```

## 本機存取與資料

服務只監聽 `127.0.0.1`。同一台電腦上的程式可以存取它。請只連接可信任的用戶端，並在 **工具管理** 停用不需要的工具。編輯可能觸發自動儲存，刪除檔案前請備份。

<a id="faq"></a>

## 常見問題

**連不上？** 確認 `/health` 回傳 `status: ok`，再核對用戶端的連接埠和 `/mcp` 路徑。若看不到工具，請重新整理清單。

**擷取畫面是空白的？** 圖片需要圖形環境。無畫面環境可使用 `scene_capture` 的 `json` 模式檢查節點結構。

## 聯絡我，互相學習

我是 Aaron（李大仙）。歡迎透過微信或電子郵件，分享你在 Godot 裡運用 AI 的經驗。

[**Aaron@vberai.com**](mailto:Aaron@vberai.com) · [查看「聯絡我」分頁](docs/assets/zh-contact.png)

<img src="addons/godot_mcp/ui/wechat.jpg" width="264" alt="WeChat · Aaron (李大仙)">

## 專案與授權

Godot 4.5.1 / 4.6.2 / 4.7.1 · macOS · [559 項實測報告](tests/ACTION_REPORT.md) · [測試指南](tests/README.md)

由 vberAI 和 LiDaxian 維護。採用[非商業使用授權](LICENSE)，商業用途需事先取得著作權人的書面許可。
