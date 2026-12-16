![vberAI · Godot MCP](docs/assets/godot-mcp.png)

<div align="center">

[简体中文](README.md) · **English** · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · [Português](README.pt.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [Tiếng Việt](README.vi.md)

</div>

# Use AI inside the Godot editor

**vberAI Godot MCP** connects your AI assistant to the project open in Godot. Ask it to inspect the scene tree, build a menu, edit a script, then run the game and verify the result with screenshots and live node properties.

The plugin runs locally in **native GDScript**. It works offline and needs no compiled extension or separate MCP process. Choose from **88 tools and 559 actions across 28 categories** in the editor dock.

[Quick start](#quick-start)　/　[Tool index](docs/TOOLS.md)　/　[Troubleshooting](#troubleshooting)　/　[vberAI Studio ↗](https://www.vberai.com/zh-CN/studio)　/　[Report an issue ↗](https://github.com/DaxianLee/godot-mcp/issues)

> [!TIP]
> **All tools work offline.** Select the vberAI logo, **Open vberAI** or the **Try Studio** card to open [vberAI Studio](https://www.vberai.com/zh-CN/studio) in your browser. The **Contact me** tab includes a WeChat QR code and email address.

## Other vberAI MCP plugins

| GitHub repository | Engine version | Installation |
| --- | --- | --- |
| [Cocos Creator 3.x ↗](https://github.com/DaxianLee/cocos-mcp-server) | 3.8+ | In **Extension Manager**, choose **Import Extension Folder** and select the extracted folder that directly contains `package.json`. |
| [Cocos Creator 2.x ↗](https://github.com/DaxianLee/cocos2x-mcp-server) | 2.4.x | Close Creator. Copy `cocos2x-mcp-server` from the extracted package into the project’s `packages/` folder, then reopen the project. |
| [Unity ↗](https://github.com/DaxianLee/unity-mcp-server) | 2022.3 LTS / Unity 6 | In **Package Manager → +**, choose **Add / Install package from tarball** and select the `.tgz` file without extracting it. |

## vberAI Studio · One lobby, two worlds

Want to change the theme without moving the buttons? Import a PSD or Figma design into **vberAI Studio** and use AI to redraw the background, icons and buttons. Look for Join Room and Create Room in each version of the lobby.

| Original · Ancient Egypt | Studio reskin · Tropical island |
| :---: | :---: |
| [![Original · Ancient Egypt](addons/godot_mcp/ui/lobby-original.webp)](https://www.vberai.com/zh-CN/studio) | [![Studio reskin · Tropical island](addons/godot_mcp/ui/lobby-tropical.webp)](https://www.vberai.com/zh-CN/studio) |

**[Try vberAI Studio with your own game UI ↗](https://www.vberai.com/zh-CN/studio)**

1. **Create in Studio**　Edit layers, cut out sprites and export the new backgrounds and icons. You can also create frame animations, voiceovers and sound effects.
2. **Check the scene in Godot**　Import the assets and swap the textures in your lobby. Ask Godot MCP to check nodes, resource references and the buttons’ `pressed` signal connections.

> Show me which methods handle the `pressed` signals for Join Room and Create Room. List missing resource references, then run the lobby scene and take a screenshot.

[Explore vberAI tools for Cocos, Unity and Godot ↗](https://vberai.com/)

## Quick start

1. **Install the plugin.** Copy [`addons/godot_mcp`](addons/godot_mcp) into your project. Check that `res://addons/godot_mcp/plugin.cfg` exists. When upgrading, disable the plugin and replace its entire folder to remove obsolete scripts.
2. **Start the server.** In Godot 4.5 or later, open **Project → Project Settings → Plugins** and enable **vberAI Godot MCP Server**. In the **vberAI MCP** dock, select **Server → Start Server**.
3. **Connect your client.** In **Quick setup**, find your installed client and select **Add server**. Reload its MCP connection and try this first request.

> Inspect my open scene. List only the root, its direct children, and the script attached to each node. Leave the project unchanged.

The default endpoint is `http://127.0.0.1:2000/mcp`. If the port is busy, the server tries the next ten ports in order. **Use the address shown in the dock.** The icon beside it copies the active URL.

By default, the panel checks vberAI for updates when you first open it and fetches release notes in the panel language if a newer version is available. The request includes no account, device ID or project data. Under **Server**, you can turn off automatic checks or select **Check for Updates** to review a skipped release. The browser opens only when you select **Open download page**. The local MCP server and all its tools work offline, even when the update service is down. Automatic checks fail silently. If a manual check fails, select **Retry** or close the dialog.

<p align="center">
  <img src="docs/assets/en-server.png" width="650" alt="The vberAI MCP server panel in Godot">
</p>

<details>
<summary><strong>Configure a client manually</strong></summary>

The Quick setup tab has entries for Cursor, Windsurf, Trae, VS Code, Kiro, Qoder, Codex, and Devin. It also provides CLI commands for Claude, Codex, and Gemini. If a client has no configuration file yet, create one in the client first or configure the server manually.

For clients that use `mcpServers` and `url`, merge this entry into the existing configuration. Keep your other servers intact.

```json
{
  "mcpServers": {
    "godot-mcp": {
      "url": "http://127.0.0.1:2000/mcp"
    }
  }
}
```

For Codex, use the following TOML entry.

```toml
[mcp_servers.godot-mcp]
url = "http://127.0.0.1:2000/mcp"
```

</details>

<details>
<summary><strong>Verify the connection from a terminal</strong></summary>

```sh
curl -sS http://127.0.0.1:2000/health

curl -sS http://127.0.0.1:2000/mcp \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"help_get","arguments":{"action":"index"}}}'
```

The first command should return `"status":"ok"`. The second lists enabled categories and actions. Visit `/api/tools` on the same local server for the complete schemas.

</details>

<details>
<summary>View the Tools and Quick setup panels</summary>

<p align="center">
  <img src="docs/assets/en-tools.png" width="650" alt="View the Tools and Quick setup panels">
</p>

<p align="center">
  <img src="docs/assets/en-config.png" width="650" alt="View the Tools and Quick setup panels">
</p>

</details>

## From the editor to a running game

| Task | Try asking your assistant | Tools |
| --- | --- | --- |
| Create a menu | Add a title, Play and Settings buttons under the current Control. Group the new nodes into one undo step and capture a preview. | `builder_tree` · `composite_ui` · `scene_capture` |
| Check a scene | Report broken node paths, missing scripts and controls outside the viewport, sorted by severity. | `validate_scene` · `refactor_deps` |
| Test an input | Launch this scene, press and release ui_accept, compare before and after screenshots, then stop the game. | `game_run` · `runtime_input` · `runtime_capture` |
| Edit a group | Find Sprite2D nodes whose names start with Enemy. Show their paths, change their opacity together and verify the result. | `refactor_batch` · `qa_check` |
| Tune an effect | Add sparkles to the selected node, reduce the particle count and inspect the shader parameters. | `particles_manage` · `particles_material` · `shader_apply` |

**The editor and the running game have separate scene trees.** Use `scene_run` for editor playback. For live inspection, save the scene and call `game_run` with `{"action":"play","scene":"res://main.tscn","bridge":true}`, substituting your scene path. Finish with `game_run` and `{"action":"stop"}`. The bridge only runs for that launch.

### Find a tool

- **In the dock**, search by name, action, or description. Expand a category to toggle individual tools. Use the menu next to search for bulk selection and folding.
- **In a client**, call `help_get` with `index`, `category`, or `tool` for the active catalog and schemas. Use `knowledge_get` for controls, signals, layout rules and script templates.
- **In this repository**, browse the [complete action reference](docs/TOOLS.md). Refresh the client’s tool cache after upgrading. Consolidated tools use only their current names.

## Local access and data

- The server binds to `127.0.0.1` only. Starting the plugin and calling MCP tools require no external account or cloud service. The logo, **Open vberAI** button and example card open [Studio](https://www.vberai.com/zh-CN/studio) in your default browser only when selected. The link includes no project data. Your AI client controls how it handles data.
- Other programs on the same machine can access the running server. Some tools write files, run projects or evaluate expressions. Connect trusted clients, disable unneeded tools and stop the server when idle.
- Scene edits can trigger autosave. Scene undo cannot restore file writes or deletions. Use version control and keep a recoverable copy before bulk edits.
- Automatic checks and the skipped version are shared across projects in `godot_mcp_updates.cfg` in the Godot editor configuration directory. Project preferences are stored in `user://godot_mcp_settings.json`. Debug mode prints request IDs and elapsed time only. Review game output in `user://vber_mcp_game.log` before sharing it.

## Troubleshooting

**Missing dock?** Confirm that **vberAI Godot MCP Server** is enabled under **Project → Project Settings → Plugins**, then select the **vberAI MCP** dock.

**Connected but no tools?** Check the enabled count under Tools and reload discovery in your client. When running multiple projects, match the client URL to the correct dock.

**How do I choose the root node?** Pass `root_type` (for example, `Control`) to `scene_management.create`. Call `open` and wait for `get_current` to report the intended path and root type before editing. For child nodes, use the `type` parameter of `node_lifecycle.create`.

**Empty screenshot?** Scene previews and game screenshots need a graphical renderer. For headless checks, use `scene_capture` in `json` mode.

## Let’s learn together

I’m Aaron (李大仙). Scan the WeChat code or email me. I’d love to hear how you use AI in Godot and which steps still take too long.

[**Aaron@vberai.com**](mailto:Aaron@vberai.com) · [Preview the Contact me tab](docs/assets/en-contact.png)

<img src="addons/godot_mcp/ui/wechat.jpg" width="264" alt="WeChat · Aaron (李大仙)">

## Development and license

Editor and runtime tests were run with Godot 4.5.1, 4.6.2 and 4.7.1 on macOS. See the [559-action test report](tests/ACTION_REPORT.md) and [reproduction guide](tests/README.md).

Maintained by **vberAI** and **LiDaxian**. Built with [Godot Engine](https://godotengine.org/) and [Model Context Protocol](https://modelcontextprotocol.io/). This repository uses a [non-commercial license](LICENSE). Commercial use requires prior written permission from the copyright holder.
