![vberAI · Godot MCP](docs/assets/godot-mcp.png)

<div align="center">

[简体中文](README.md) · [English](README.EN.md) · [繁體中文](README.zh-TW.md) · **日本語** · [한국어](README.ko.md) · [Español](README.es.md) · [Português](README.pt.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [Tiếng Việt](README.vi.md)

</div>

# AI で Godot エディターを操作する

**vberAI Godot MCP** は AI アシスタントを編集中のプロジェクトに接続します。シーンツリーを調べ、UI を組み立て、スクリプトを修正してから、ゲームの画面とノードの値で結果を確認できます。

**Godot 4.5+**　·　**28 カテゴリ · 88 ツール · 559 アクション**

[クイックスタート](#start)　/　[ツール一覧](docs/TOOLS.md)　/　[よくある質問](#faq)　/　[vberAI Studio ↗](https://www.vberai.com/zh-CN/studio)　/　[GitHub Issues ↗](https://github.com/DaxianLee/godot-mcp/issues)

> [!TIP]
> **すべてのツールをオフラインで使えます。** Godot 標準の GDScript で動作し、ビルドも別プロセスの起動も不要です。vberAI ロゴ、**vberAI を開く** ボタン、**Studio を試す** カードのいずれかをクリックすると、ブラウザーで [vberAI Studio](https://www.vberai.com/zh-CN/studio) が開きます。

## その他の vberAI MCP プラグイン

| GitHub リポジトリ | エンジンのバージョン | インストール方法 |
| --- | --- | --- |
| [Cocos Creator 3.x ↗](https://github.com/DaxianLee/cocos-mcp-server) | 3.8+ | **Extension Manager** で **Import Extension Folder** を選び、展開したフォルダーのうち `package.json` が直下にあるものを指定します。 |
| [Cocos Creator 2.x ↗](https://github.com/DaxianLee/cocos2x-mcp-server) | 2.4.x | Creator を閉じ、展開した `cocos2x-mcp-server` フォルダーをプロジェクトの `packages/` にコピーして、プロジェクトを開き直します。 |
| [Unity ↗](https://github.com/DaxianLee/unity-mcp-server) | 2022.3 LTS / Unity 6 | **Package Manager → +** で **Add / Install package from tarball** を選び、`.tgz` ファイルを展開せずに指定します。 |

## vberAI Studio · 同じロビーを古代エジプトから南の島へ

ボタンの配置を保ったままテーマを変えてみませんか。PSD や Figma のデザインを **vberAI Studio** に取り込み、AI で背景やアイコン、ボタンを描き替えられます。

| 変更前 · 古代エジプト | Studio で変更後 · 南の島 |
| :---: | :---: |
| [![変更前 · 古代エジプト](addons/godot_mcp/ui/lobby-original.webp)](https://www.vberai.com/zh-CN/studio) | [![Studio で変更後 · 南の島](addons/godot_mcp/ui/lobby-tropical.webp)](https://www.vberai.com/zh-CN/studio) |

**[自分のゲーム UI で vberAI Studio を試す ↗](https://www.vberai.com/zh-CN/studio)**

1. **Studio で素材を制作**　レイヤーを編集し、スプライトを切り抜いて、新しい背景やアイコンを書き出します。連番アニメーションや音声、効果音も作成できます。
2. **Godot で動作確認**　素材を取り込み、ロビーのテクスチャを差し替えます。Godot MCP でノード、リソースの参照、ボタンの `pressed` シグナルの接続を確認します。

> 入室ボタンと部屋作成ボタンの `pressed` シグナルの接続先を調べ、参照切れのリソースを一覧にしてから、ロビーを実行してスクリーンショットを撮って。

[vberAI の Cocos・Unity・Godot 向けツールを見る ↗](https://vberai.com/)

<a id="start"></a>

## クイックスタート

1. [`addons/godot_mcp`](addons/godot_mcp) をプロジェクトにコピーし、`res://addons/godot_mcp/plugin.cfg` があることを確認します。更新時はプラグインを無効にしてフォルダーごと置き換えます。
2. 「プロジェクト → プロジェクト設定 → プラグイン」で **vberAI Godot MCP Server** を有効にします。右側の vberAI MCP で **サーバー** を開き、**サーバー起動** を押します。
3. **クイック設定** でインストール済みのクライアントを探し、**自動設定** を選びます。再接続後に次の指示を試してください。

> 現在のシーンのルート、直下の子ノード、各ノードに付いたスクリプトを一覧にしてください。プロジェクトは変更しないでください。

既定の接続先は `http://127.0.0.1:2000/mcp` です。ポートが使用中の場合は、続く 10 個のポートを順番に試します。パネルに表示された接続先をコピーしてください。

既定ではパネルを開くと vberAI に更新を問い合わせ、新版がある場合はパネルの言語で変更履歴を取得します。アカウント、端末 ID、プロジェクトの内容は送信しません。サーバータブで自動確認を無効にしたり、手動で確認したりできます。ダウンロードページはクリック時のみ開きます。オフラインでもローカルの MCP サーバーを起動し、すべてのツールを使えます。自動確認に失敗してもダイアログは表示されません。手動確認に失敗した場合は「再試行」を選ぶか、ダイアログを閉じてください。

<p align="center">
  <img src="docs/assets/en-server.png" width="650" alt="vberAI · Godot MCP">
</p>

<details>
<summary>クライアントを手動で設定する</summary>

次のクライアントに対応しています。設定ファイルがない場合はクライアントで作成するか、対応する例を既存の設定に追加してください。他のサーバー設定は残します。手動設定には Claude、Codex、Gemini の CLI コマンドもあります。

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
<summary>ターミナルで接続を確認する</summary>

```sh
curl -sS http://127.0.0.1:2000/health

curl -sS http://127.0.0.1:2000/mcp \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"help_get","arguments":{"action":"index"}}}'
```

</details>

<details>
<summary>ツールと接続設定の画面を見る</summary>

<p align="center">
  <img src="docs/assets/en-tools.png" width="650" alt="ツールと接続設定の画面を見る">
</p>

<p align="center">
  <img src="docs/assets/en-config.png" width="650" alt="ツールと接続設定の画面を見る">
</p>

</details>

## エディターとゲームで試せる指示

| Godot | MCP |
| --- | --- |
| 選択中の Control の下にタイトル、スタートボタン、設定ボタンのあるメニューを作り、プレビューを撮ってください。 | `builder_tree` · `composite_ui` · `scene_capture` |
| 無効なノードパス、見つからないスクリプト、画面外のコントロールを報告してください。 | `validate_scene` · `refactor_deps` |
| ゲームを起動して ui_accept を押して離し、操作前後の画面を比較してから終了してください。 | `game_run` · `runtime_input` · `runtime_capture` |

`scene_run` はエディターの再生を制御します。実行中のゲームを調べるには、シーンを保存し、下のパスを差し替えて `game_run` に渡します。終了時は `stop` を呼び出します。

```json
{"action":"play","scene":"res://main.tscn","bridge":true}
```

## ローカル接続とデータ

サーバーは `127.0.0.1` のみで待ち受けます。同じマシン上のプログラムからアクセスできます。信頼できるクライアントだけを接続し、**ツール管理** で不要なツールを無効にしてください。自動保存される操作もあるため、一括編集の前にバックアップを取ってください。

<a id="faq"></a>

## よくある質問

**接続できない場合**　`/health` が `status: ok` を返すか確認し、クライアントのポートと `/mcp` を照合します。ツールが表示されない場合は一覧を更新します。

**画像が空の場合**　スクリーンショットには描画環境が必要です。ヘッドレス環境では `scene_capture` の `json` モードで構造を確認できます。

## 一緒に学びましょう

Aaron（李大仙）です。WeChat またはメールで、Godot での AI 活用について情報交換しましょう。

[**Aaron@vberai.com**](mailto:Aaron@vberai.com) · [連絡先タブを見る](docs/assets/en-contact.png)

<img src="addons/godot_mcp/ui/wechat.jpg" width="264" alt="WeChat · Aaron (李大仙)">

## 開発とライセンス

Godot 4.5.1 / 4.6.2 / 4.7.1 · macOS · [全 559 アクションのテスト結果](tests/ACTION_REPORT.md) · [テスト手順](tests/README.md)

vberAI と LiDaxian が保守しています。[非商用ライセンス](LICENSE)を適用しています。商用利用には著作権者の事前の書面による許可が必要です。
