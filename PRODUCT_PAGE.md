# vberAI · Godot MCP 功能概览

在 Godot 4.5+ 编辑器中，用自然语言检查场景、编辑资源并验证运行效果。插件使用原生 GDScript，本地 MCP 服务可离线运行。接入 AI 助手时，请复制面板显示的地址，默认是 `http://127.0.0.1:2000/mcp`。

[安装与连接](README.md#快速开始) · [完整工具表](docs/TOOLS.md) · [实测报告](tests/ACTION_REPORT.md)

## 按任务找工具

下表按开发场景选取常用工具。表格里的 `工具.动作` 表示调用工具时把动作名传入 `action`。例如，`node_transform.get_transform` 对应工具 `node_transform` 和参数 `{"action":"get_transform","path":"Player"}`。

| 你想做什么 | 可以怎样操作 | 从这些动作开始 |
| --- | --- | --- |
| 理清场景结构 | 查看当前场景树，按名称定位节点，核对按钮连接到了哪个方法 | `scene_hierarchy.get_tree`、`node_query.find_by_name`、`node_signal.get_connections` |
| 搭建场景 | 从节点描述创建子树，实例化已有场景，调整父子关系和分组 | `builder_tree.tree`、`node_lifecycle.instantiate`、`node_hierarchy.reparent`、`node_group.add` |
| 调整布局 | 查看节点位置、旋转和缩放，核对控件的锚点和边距 | `node_transform.get_transform`、`ui_control.get_layout`、`ui_control.set_anchor_preset` |
| 修改脚本 | 给选定节点创建并挂载脚本，添加函数，检查脚本 | `script_attach.create_and_attach`、`script_edit.add_function`、`script_manage.validate` |
| 替换资源 | 搜索项目中的纹理，查看引用它的文件，替换指定节点的贴图 | `resource_query.search`、`refactor_deps.references`、`resource_texture.assign_to_node` |
| 编辑动画 | 添加关键帧，配置状态切换方式和过渡时长，再播放预览 | `animation_track.add_key`、`animation_state_machine.add_transition`、`animation_player.play` |
| 制作 2D 地图 | 用图集创建瓦片资源，填充矩形区域，查询已用范围 | `tilemap_tileset.create_atlas`、`tilemap_cells.fill_rect`、`tilemap_cells.get_used_rect` |
| 构建 3D 场景 | 烘焙 CSG 网格，放置 GridMap 单元格，批量排列实例 | `geometry_csg.bake_mesh`、`geometry_gridmap.set_cell`、`geometry_multimesh.set_transform` |
| 调整物理与寻路 | 配置碰撞层，执行射线查询，烘焙导航网格并检查路径 | `node_physics.set_collision_layer`、`physics_physics_query.raycast`、`navigation_manage.bake`、`navigation_manage.get_path` |
| 调整视觉效果 | 设置材质和着色器参数，调整灯光，应用粒子预设 | `material_material.set_property`、`shader_apply.set_param`、`lighting_light.set_energy`、`particles_manage.set_preset` |
| 管理音频 | 调整播放器所属总线和总线音量，添加效果并保存布局 | `audio_player.set_bus`、`audio_bus.set_volume`、`audio_bus.add_effect`、`audio_bus.save_layout` |
| 检查项目 | 查找失效引用、断开的信号和完全超出视口的控件，验证指定节点的属性 | `refactor_deps.broken`、`validate_scene.validate`、`qa_check.run` |

## 示例一 · 更换贴图后检查位置

> 把场景里 Player 下的 Sprite2D 换成 res://sprites/player.png。保留现有变换，告诉我原图尺寸、当前帧在画布上的边界，以及父节点的路径。

确保资源已放入项目并完成导入。下面是传给 `tools/call` 的参数，请按实际项目替换路径。

```json
{
  "name": "resource_texture",
  "arguments": {
    "action": "assign_to_node",
    "node_path": "Player/Sprite2D",
    "texture_path": "res://sprites/player.png"
  }
}
```

返回的 `texture_size` 是原始纹理的像素尺寸。给以下节点的 `texture` 属性赋值时，还会返回 `sprite_info`。

- **Sprite2D** 的 `display_size` 表示变换后当前帧两条边的长度。`bounds` 是画布坐标中与坐标轴对齐的包围框，已计入偏移、旋转和父节点变换。旋转后，两组尺寸可能不同。
- **TextureRect** 的 `bounds` 表示整个控件的范围。保持比例缩放时，控件内部可能留白。
- **Sprite3D** 返回三维坐标、缩放和 `pixel_size`。要看相机中的实际效果，请截取游戏画面。

## 示例二 · 核对运行时交互

> 运行已保存的主菜单，记录按下 ui_accept 前后的画面和当前场景树。检查是否进入游戏，然后停止运行。

1. 用 `scene_management.save` 保存当前场景。如果只需要在编辑器中播放，可用 `scene_run.play_current`。
2. 需要读取游戏状态或模拟输入时，用 `game_run.play` 启动已保存的场景，传入场景路径和 `"bridge": true`。等待 `game_run.status` 返回 `"bridge_connected": true`。
3. 先用 `runtime_capture.screenshot` 截图，依次调用 `runtime_input.action_press` 和 `runtime_input.action_release`，再截图并用 `runtime_inspect.get_scene_tree` 核对变化。
4. 用 `game_run.stop` 停止游戏。排查报错时，可查看 `game_run.get_errors`。

## 继续查找

完整清单包含 **28 个分类、88 个工具、559 个动作**。面板中可以按需停用工具。用 `help_get.index` 查看当前启用的工具，或用 `help_get.tool` 查看指定工具的参数。

[联系作者](mailto:Aaron@vberai.com) · [反馈问题](https://github.com/DaxianLee/godot-mcp/issues)
