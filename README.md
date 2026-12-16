![vberAI · Godot MCP](docs/assets/godot-mcp.png)

<div align="center">

**简体中文** · [English](README.EN.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · [Português](README.pt.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Русский](README.ru.md) · [Tiếng Việt](README.vi.md)

</div>

# 用 AI 操作 Godot 编辑器

**vberAI Godot MCP** 把 AI 助手接入正在使用的 Godot 项目。让它读取场景树、搭建界面、修改脚本，再运行游戏，通过截图和节点属性核对结果。

插件完全使用 **Godot 原生 GDScript**，可离线运行。复制插件目录即可使用，无需编译扩展或另外启动服务进程。当前提供 **28 个分类、88 个工具和 559 个动作**，可在编辑器中按需启用。

[快速开始](#快速开始)　/　[完整工具表](docs/TOOLS.md)　/　[常见问题](#常见问题)　/　[vberAI Studio ↗](https://www.vberai.com/zh-CN/studio)　/　[反馈问题 ↗](https://github.com/DaxianLee/godot-mcp/issues)

> [!TIP]
> **全部工具均可离线使用。** 点击 vberAI 标志、右上角的「打开 vberAI」或下方的「体验 Studio」卡片，即可在浏览器中访问 [vberAI Studio](https://www.vberai.com/zh-CN/studio)。「联系我」页提供微信二维码和邮箱。

## 其他 vberAI MCP 插件

| GitHub 仓库 | 引擎版本 | 安装方式 |
| --- | --- | --- |
| [Cocos Creator 3.x ↗](https://github.com/DaxianLee/cocos-mcp-server) | 3.8+ | 在 **扩展 → 扩展管理器** 中选择 **导入扩展文件夹**，选中解压后直接包含 `package.json` 的目录。 |
| [Cocos Creator 2.x ↗](https://github.com/DaxianLee/cocos2x-mcp-server) | 2.4.x | 关闭 Creator，将安装包中的 `cocos2x-mcp-server` 文件夹复制到项目的 `packages/`，再重新打开项目。 |
| [Unity ↗](https://github.com/DaxianLee/unity-mcp-server) | 2022.3 LTS / Unity 6 | 在 **Package Manager → +** 中选择 **Add / Install package from tarball**，直接选取 `.tgz` 文件，无需解压。 |

## vberAI Studio · 同一个大厅，从古埃及到热带海岛

想把古埃及大厅搬到热带海岛，又不想重新摆放按钮？把 PSD 或 Figma 设计稿导入 **vberAI Studio**，用 AI 重绘背景、图标和按钮。对照下图，看看“加入房间”和“创建房间”的位置。

| 原版 · 古埃及 | Studio 换肤 · 热带海岛 |
| :---: | :---: |
| [![原版 · 古埃及](addons/godot_mcp/ui/lobby-original.webp)](https://www.vberai.com/zh-CN/studio) | [![Studio 换肤 · 热带海岛](addons/godot_mcp/ui/lobby-tropical.webp)](https://www.vberai.com/zh-CN/studio) |

**[用自己的游戏界面试试 vberAI Studio ↗](https://www.vberai.com/zh-CN/studio)**

1. **在 Studio 制作美术**　逐层抠图、换肤，导出新的背景和图标。还可以为大厅制作序列帧动画、配音和音效。
2. **在 Godot 验证交互**　把素材导入项目，替换大厅场景中的纹理。让 Godot MCP 检查节点、资源引用和按钮的 `pressed` 信号连接。

> 检查大厅里“加入房间”和“创建房间”按钮的 `pressed` 信号分别连到了哪个方法，列出缺失的资源引用，再运行场景并截图。

[探索 vberAI 的 Cocos、Unity 和 Godot 工具 ↗](https://vberai.com/)

## 快速开始

1. **安装插件**　将仓库内的 [`addons/godot_mcp`](addons/godot_mcp) 复制到项目中。确认路径为 `res://addons/godot_mcp/plugin.cfg`。升级时请先停用插件，替换整个目录，避免旧脚本残留。
2. **启动本机服务**　在 Godot 4.5 或更高版本中打开项目，进入 **项目 → 项目设置 → 插件**，启用 **vberAI Godot MCP Server**。在右侧 **vberAI MCP → 服务器** 点击 **启动服务器**。
3. **连接客户端**　在 **一键配置** 页找到已安装的客户端，点击 **添加配置**。重新加载客户端的 MCP 连接，再发出下方的第一条指令。

> 请读取当前场景，只列出根节点、直接子节点和每个节点挂载的脚本。不要修改项目。

默认地址是 `http://127.0.0.1:2000/mcp`。端口被占用时，插件会依次尝试后续 10 个端口。**请以服务器页显示的地址为准**，点击地址旁的图标即可复制。

首次打开面板时，插件默认向 vberAI 查询版本，有新版时按面板语言获取更新日志。请求不包含账号、设备标识或项目内容。在「服务器」中可以关闭自动检查，或点击「检查更新」手动查看已跳过的版本。点击「前往下载页」才会打开浏览器。断网或更新服务器不可用时，本机 MCP 仍可启动并使用全部工具。自动检查失败不会弹窗，手动检查失败可点「重试」或关闭窗口。

<p align="center">
  <img src="docs/assets/zh-server.png" width="650" alt="Godot 编辑器中的 vberAI MCP 服务器面板">
</p>

<details>
<summary><strong>手动配置客户端</strong></summary>

配置页面支持 Cursor、Windsurf、Trae、VS Code、Kiro、Qoder、Codex 和 Devin，也可复制 Claude、Codex 和 Gemini 的命令行配置。如果客户端还没有配置文件，请先在客户端内创建，或使用手动配置。

对于使用 `mcpServers` 和 `url` 的客户端，把下面的条目合并到现有配置，保留其他服务。

```json
{
  "mcpServers": {
    "godot-mcp": {
      "url": "http://127.0.0.1:2000/mcp"
    }
  }
}
```

支持 TOML 的 Codex 配置使用以下条目。

```toml
[mcp_servers.godot-mcp]
url = "http://127.0.0.1:2000/mcp"
```

</details>

<details>
<summary><strong>用终端验证连接</strong></summary>

```sh
curl -sS http://127.0.0.1:2000/health

curl -sS http://127.0.0.1:2000/mcp \
  -H 'Content-Type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"help_get","arguments":{"action":"index"}}}'
```

第一条命令应返回 `"status":"ok"`。第二条返回当前已启用的工具分类和动作。还可以在浏览器里打开本机的 `/api/tools` 查看参数定义。

</details>

<details>
<summary>查看工具管理和一键配置面板</summary>

<p align="center">
  <img src="docs/assets/zh-tools.png" width="650" alt="查看工具管理和一键配置面板">
</p>

<p align="center">
  <img src="docs/assets/zh-config.png" width="650" alt="查看工具管理和一键配置面板">
</p>

</details>

## 从场景到运行画面

| 想完成的工作 | 可以直接发给助手的指令 | 相关工具 |
| --- | --- | --- |
| 创建菜单 | 在当前 Control 下搭一个带标题、开始和设置按钮的菜单。把新增节点放进一次撤销操作，完成后截一张预览图。 | `builder_tree` · `composite_ui` · `scene_capture` |
| 检查场景 | 找出失效的节点路径、丢失的脚本和越出视口的控件，按严重程度列出问题。 | `validate_scene` · `refactor_deps` |
| 验证输入 | 启动当前场景，模拟按下并释放 ui_accept，比较操作前后的游戏画面，再停止游戏。 | `game_run` · `runtime_input` · `runtime_capture` |
| 批量调整 | 找出当前场景中名字以 Enemy 开头的 Sprite2D，先列出路径，再统一修改透明度并检查结果。 | `refactor_batch` · `qa_check` |
| 调整效果 | 给选定节点添加火花粒子，调低发射数量，并检查着色器参数。 | `particles_manage` · `particles_material` · `shader_apply` |

**编辑器与游戏各有独立的场景树。** `scene_run` 使用编辑器的播放控制。需要读取运行时状态时，先保存场景，再调用 `game_run`，传入 `{"action":"play","scene":"res://main.tscn","bridge":true}`，将路径替换为你的场景。结束后调用 `game_run` 的 `stop`。运行时桥接仅对本次启动生效。

### 查找合适的工具

- **在面板里**，按名称、动作或说明搜索。展开分类可切换单个工具，右上角菜单可批量选择与折叠。
- **在客户端里**，调用 `help_get` 的 `index`、`category` 或 `tool` 查看当前可用工具和参数。用 `knowledge_get` 查询控件、信号、布局与脚本模板。
- **在仓库里**，可按任务查阅 [功能概览与操作示例](PRODUCT_PAGE.md)，或按名称查阅 [完整工具与动作表](docs/TOOLS.md)。升级后请刷新客户端的工具缓存。

## 本机运行与数据边界

- 服务仅监听 `127.0.0.1`。插件启动和 MCP 调用不依赖外部账号或云端接口。只有主动点击面板中的品牌标志、按钮或换肤卡片时，才会在系统浏览器中打开 [Studio](https://www.vberai.com/zh-CN/studio)，链接不携带项目参数。AI 客户端如何处理数据取决于其自身设置。
- 同机程序可访问运行中的服务。部分工具能改写文件、运行项目或执行表达式。只连接可信客户端，按需禁用工具，不使用时停止服务。
- 场景修改可能触发自动保存。文件写入和删除无法通过场景撤销恢复。建议使用版本控制，并在批量改动前保留可恢复的副本。
- 自动检查开关和跳过的版本保存在 Godot 编辑器配置目录的 `godot_mcp_updates.cfg` 中，所有项目共用。项目设置保存在 `user://godot_mcp_settings.json`。调试模式仅输出请求编号与耗时。`game_run` 的游戏输出写入项目本地的 `user://vber_mcp_game.log`，分享前请检查内容。

## 常见问题

**找不到面板？** 在「项目 → 项目设置 → 插件」里确认已启用 **vberAI Godot MCP Server**，然后在编辑器停靠区选择 **vberAI MCP**。

**连接成功却看不到工具？** 在工具管理页检查启用数量，刷新客户端工具列表。多个项目同时运行时，逐一核对服务器页中的端口。

**如何指定新场景的根节点？** 调用 `scene_management.create` 时传入 `root_type`，例如 `Control`。用 `open` 打开文件，等 `get_current` 返回目标路径和根节点类型后再编辑。添加子节点时用 `node_lifecycle.create` 的 `type` 参数。

**截图为空？** 场景预览和游戏截图需要图形渲染环境。无显示设备时可使用 `scene_capture` 的 `json` 模式检查结构。

## 联系我，互相学习

我是 Aaron（李大仙）。欢迎加微信或发邮件，聊聊你在 Godot 里用 AI 解决了什么问题，还有哪些步骤值得一起改进。

[**Aaron@vberai.com**](mailto:Aaron@vberai.com) · [查看「联系我」选项卡](docs/assets/zh-contact.png)

<img src="addons/godot_mcp/ui/wechat.jpg" width="264" alt="WeChat · Aaron (李大仙)">

## 开发与许可

已在 macOS 上使用 Godot 4.5.1、4.6.2 和 4.7.1 完成编辑器和运行时测试。查看 [559 项动作实测报告](tests/ACTION_REPORT.md) 或按 [测试指南](tests/README.md) 复测。

由 **vberAI** 与 **LiDaxian** 维护。基于 [Godot Engine](https://godotengine.org/) 和 [Model Context Protocol](https://modelcontextprotocol.io/)。本仓库沿用 [非商业使用许可](LICENSE)，商业使用须事先取得著作权人的书面许可。
