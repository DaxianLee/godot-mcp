# Godot MCP · 集成测试 / Integration tests

[简体中文](../README.md) · [English](../README.EN.md) · [工具索引 / Tool index](../docs/TOOLS.md)

> **仅在可丢弃的空项目里运行。** 测试会创建文件、修改和保存场景、执行撤销与重做、启动游戏并截取编辑器窗口。请先确认端口属于测试项目，窗口中没有私人信息。
>
> **Use a disposable, empty project.** These tests write files, save scenes, exercise undo and redo, launch a game and capture the editor window. Check the target port and keep private information out of the window.

## 文档与品牌检查 / Documentation and branding

```sh
python3 tests/integration/test_brand.py
```

离线核对 11 种语言的 README、图片、JSON 和 TOML 示例、20 种面板语言及对外链接。此检查不启动 Godot，也不打开外部网站。

Checks the 11 localized READMEs, images, configuration examples, 20 panel locales and public destinations offline. No editor or browser is required.

## 更新检查 / Update checks

```sh
python3 tests/integration/test_updates.py --godot godot
```

使用 Python 3.10+ 和 Godot 图形编辑器。脚本在临时项目中使用本机模拟更新服务，拦截浏览器和剪贴板操作。测试覆盖自动与手动检查、原窗重试、重复请求、日志与语言回退、跨项目跳过版本、下载地址校验、超时与取消。还会在临时端口启停本机 MCP 服务，检查复制提示能否及时清除。不会访问线上更新服务或安装插件。

Use Python 3.10+ and a graphical Godot editor. The runner points a disposable copy at a loopback feed and intercepts browser and clipboard operations. It tests automatic and manual checks, retries in the same dialog, duplicate requests, localized notes and fallback, skipped releases across projects, download links, timeouts and cancellation. It also restarts a local MCP server on a temporary port to verify that copy feedback clears. It does not contact the live update service or install updates.

启动时，模拟更新服务会延迟响应。测试会在请求仍未完成时启动本机 MCP，通过 HTTP 初始化连接、列出工具并调用 `editor_status.get_info`。检查超时、服务返回 503、服务停止监听及关闭手动检查失败弹窗后，都会重复验证这三项操作。

The feed delays its first response. While that check is pending, the test starts the local MCP server, initializes a connection over HTTP, lists tools and calls `editor_status.get_info`. It repeats these checks after a timeout, an HTTP 503, a refused connection and dismissal of a failed manual check.

## 全量动作测试 / Full action matrix

[逐项报告](ACTION_REPORT.md) · [559 项结果 / Results](action_results.csv) · [用例 / Cases](actions/cases.py)

在仓库根目录运行。需要 Python 3.10+ 和 Godot 图形编辑器，已在 4.5.1、4.6.2 和 4.7.1 上验证。将 `godot` 换为本机可执行文件路径即可。运行器会创建新的临时工程和用户目录，自动分配本地端口并核对项目路径。它会启动游戏、操作测试窗口并模拟鼠标和键盘，请在空闲的图形会话中运行。

Run from the repository root with Python 3.10+ and a graphical Godot executable. Tested with 4.5.1, 4.6.2 and 4.7.1. The runner creates a disposable project and home, assigns a local port, and verifies project identity before editing. Use an idle desktop session for game windows, mouse and keyboard input.

```sh
python3 tests/actions/run.py --godot godot
```

首行输出结果目录。检查 `failures.json`、`diagnostics.json` 和 `exit.json`。仅复测部分功能可加 `--only animation scenes runtime`。测试结果包含项目副本、截图和本地日志，请勿将整个目录上传至仓库。

The first line gives the result directory. Check the failure, diagnostic and exit files. To rerun selected suites append `--only animation scenes runtime`. Keep raw files, screenshots and local logs private.

### 可选的 C++ 对照 / Optional C++ comparison

使用独立、可在本机运行的 C++ 测试构建，路径指向包含 `godot_mcp.gdextension` 和已编译库的插件目录。两次运行依次进行，输出目录必须尚不存在。参考版出现失败时保留结果，确认所有动作均已执行后再生成对照表。第三条命令只导出统计和字段名。

Use a local C++ test build containing the extension descriptor and compiled library. Run the editors in sequence, each with a new output directory. The reference run can exit with failures. Inspect its log and confirm coverage before comparing. Only counts, status and field names are exported.

```sh
results=$(mktemp -d)
python3 tests/actions/run.py --godot godot --output "$results/native"
python3 tests/actions/run.py --godot godot --reference /path/to/test-build/addons/godot_mcp --output "$results/cpp"
python3 tests/actions/compare.py "$results/native" "$results/cpp" "$results/results.csv"
```

## 现有服务的集成测试 / Integration tests against a running editor

1. 在 Godot 图形编辑器新建空项目。将本仓库的 `addons/godot_mcp` 复制到测试项目内，等待导入完成，启用插件。
2. 在“工具”页启用全部工具，启动服务。检查服务页显示的端口。下文以 `2000` 为例。
3. 在本仓库根目录使用 Python 3.10 或更高版本按以下顺序运行。脚本只使用标准库。重复整套测试时请另建空项目。

Create an empty project in the Godot graphical editor. Copy the add-on into its `addons` directory, wait for import, enable the plugin and all tools, and start the server. Run the commands in order from this repository with Python 3.10+ and its standard library. Substitute the port shown on the Server tab. Use a fresh project for each full run.

```sh
python3 tests/integration/mcp_regression.py --port 2000
python3 tests/integration/test_undo_atomicity.py http://127.0.0.1:2000
python3 tests/integration/test_capture_roundtrip.py http://127.0.0.1:2000
python3 tests/integration/test_widget_gallery.py --url http://127.0.0.1:2000
python3 tests/integration/test_native.py --port 2000 --graphics
```

`test_native.py` 最后会故意触发一次 GDScript 语法错误和一次 `Probe: missing asset` 运行时错误，以验证错误消息、文件和行号。两条预期诊断均定位到第 3 行。

The last check in `test_native.py` deliberately triggers a GDScript parse error and a runtime error with the message `Probe: missing asset`. It checks the message, file and line for each error. Both should point to line 3.

## 覆盖范围 / Coverage

| 脚本 / Script | 检查项 / Checks |
| --- | --- |
| `mcp_regression.py` | 创建测试场景，测试 28 种控件及常用编辑操作。 Creates the initial scene and exercises 28 controls and common edits. |
| `test_undo_atomicity.py` | 一次撤销和重做完整子树。 Undoes and redoes a subtree in one step each. |
| `test_capture_roundtrip.py` | 捕获节点结构，重建后比较。 Rebuilds a captured tree and compares its structure. |
| `test_widget_gallery.py` | 批量创建、捕获并校验控件。 Builds, captures and validates the widget gallery. |
| `test_native.py` | 协议发现、工具去重、编辑器动作、场景渲染、运行时桥接与输入。 Checks discovery, unique tool names, editing, rendering, runtime inspection and input. |

[动作基线](fixtures/cpp_actions.json) 来自 C++ 实现，覆盖 62 个工具的 276 个动作。测试同时比对实时工具清单与仓库里的工具索引。目录检查能发现漏项、重名及已废弃的入口。本节脚本只执行代表性场景，全量测试使用上面的独立运行器。省略 `--graphics` 会跳过截图断言。

The [action baseline](fixtures/cpp_actions.json) covers 276 actions across 62 tools from the C++ implementation. The live catalog is also checked against the tool index for missing, duplicate or retired entries. These five scripts exercise representative workflows. Use the independent runner above for all actions. Omitting `--graphics` skips screenshot assertions.
