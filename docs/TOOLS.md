# Godot MCP · 工具索引 / Tool index

[简体中文](../README.md) · [English](../README.EN.md) · [测试 / Tests](../tests/README.md)

**28 categories · 88 tools · 559 actions**

下表列出全部工具。面板中停用的工具会从客户端列表中移除。查询参数、类型和必填项时，将下面的 `scene_management` 换成对应工具名。

The table lists every tool. The editor only exposes enabled tools to clients. Replace `scene_management` below to look up a tool’s parameters and required fields.

```json
{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"help_get","arguments":{"action":"tool","tool":"scene_management"}}}
```

## 场景 · Scenes

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `scene_capture` | `capture` |
| `scene_hierarchy` | `get_tree` · `get_selected` · `select` |
| `scene_management` | `get_current` · `open` · `save` · `save_as` · `create` · `close` · `reload` |
| `scene_run` | `play_main` · `play_current` · `play_custom` · `stop` · `restart` |

## 节点 · Nodes

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `node_call` | `call` · `call_deferred` · `propagate_call` · `has_method` · `get_method_list` |
| `node_group` | `list` · `add` · `remove` · `is_in` · `get_nodes` · `get_first` · `count` · `call_group` · `notify_group` · `set_group` |
| `node_hierarchy` | `reparent` · `reorder` · `move_up` · `move_down` · `move_to_front` · `move_to_back` · `set_owner` · `get_owner` |
| `node_lifecycle` | `create` · `delete` · `duplicate` · `instantiate` · `replace` · `request_ready` |
| `node_metadata` | `get` · `set` · `has` · `remove` · `list` |
| `node_physics` | `get_collision_info` · `set_collision_layer` · `set_collision_mask` · `apply_impulse` · `apply_force` · `apply_torque` · `set_linear_velocity` · `set_angular_velocity` · `add_collision_layer` · `remove_collision_layer` · `add_collision_mask` · `remove_collision_mask` · `set_physics_process` |
| `node_process` | `get_status` · `set_process` · `set_input` · `set_unhandled_input` · `set_unhandled_key_input` · `set_shortcut_input` · `set_process_mode` · `set_process_priority` · `set_physics_priority` |
| `node_property` | `get` · `set` · `list` · `reset` · `revert` |
| `node_query` | `find_by_name` · `find_by_type` · `find_children` · `find_parent` · `get_info` · `get_children` · `get_path_to` · `tree_string` · `get_properties` |
| `node_signal` | `list` · `has` · `get_info` · `list_all_connections` · `get_connections` · `get_incoming` · `connect` · `disconnect` · `disconnect_all` · `is_connected` · `emit` · `add_user_signal` · `remove_user_signal` |
| `node_transform` | `set_position` · `set_rotation` · `set_rotation_degrees` · `set_scale` · `get_transform` · `move` · `rotate` · `look_at` · `reset` · `set_transform` |
| `node_visibility` | `show` · `hide` · `toggle` · `is_visible` · `set_z_index` · `set_z_relative` · `set_y_sort` · `set_modulate` · `set_self_modulate` · `set_layer` |

## 脚本 · Script

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `script_attach` | `attach` · `detach` · `get_attached` · `create_and_attach` |
| `script_edit` | `add_function` · `remove_function` · `add_variable` · `add_signal` · `add_export` · `get_functions` · `get_variables` |
| `script_manage` | `create` · `read` · `write` · `get_info` · `delete` · `validate` |
| `script_open` | `open` · `open_at_line` · `close` · `get_open_scripts` |

## 游戏运行 · Run game

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `game_run` | `play` · `stop` · `get_output` · `get_errors` · `status` |

## 运行时 · Runtime

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `runtime_capture` | `screenshot` |
| `runtime_control` | `set_property` · `call_method` · `eval` · `emit_signal` · `pause` · `resume` · `quit` |
| `runtime_input` | `action_press` · `action_release` · `key` · `mouse_click` · `mouse_move` · `type_text` |
| `runtime_inspect` | `get_scene_tree` · `get_node_info` · `get_property` · `find_nodes` · `get_performance` |

## 构建 · Builder

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `builder_tree` | `tree` |

## 组合 · Composite

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `composite_theme` | `theme` |
| `composite_ui` | `ui` |

## 校验 · Validation

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `validate_scene` | `validate` |

## 质量检查 · Checks

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `qa_check` | `run` |

## 重构 · Refactoring

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `refactor_batch` | `find_by_type` · `set_property` · `list_types` |
| `refactor_deps` | `references` · `dependencies` · `broken` |

## 编辑器 · Editor

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `editor_filesystem` | `select_file` · `get_selected` · `get_current_path` · `scan` · `reimport` |
| `editor_inspector` | `edit_object` · `get_edited` · `refresh` · `get_selected_property` · `inspect_resource` |
| `editor_notification` | `toast` · `popup` · `confirm` |
| `editor_plugin` | `list` · `is_enabled` · `enable` · `disable` |
| `editor_screenshot` | `capture` |
| `editor_settings` | `get` · `set` · `list_category` · `reset` |
| `editor_status` | `get_info` · `get_main_screen` · `set_main_screen` · `get_distraction_free` · `set_distraction_free` |
| `editor_undo_redo` | `get_history` · `undo` · `redo` · `create_action` · `commit_action` · `add_do_property` · `add_undo_property` · `add_do_method` · `add_undo_method` · `merge_mode` · `clear` |

## 项目 · Project

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `project_autoload` | `list` · `add` · `remove` · `reorder` |
| `project_info` | `get_info` · `get_settings` · `get_features` · `get_export_presets` |
| `project_input` | `list_actions` · `get_action` · `add_action` · `remove_action` · `add_binding` · `remove_binding` |
| `project_settings` | `set` · `reset` · `list_category` |

## 文件系统 · Filesystem

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `filesystem_directory` | `list` · `create` · `delete` · `exists` · `get_files` |
| `filesystem_file` | `read` · `write` · `append` · `delete` · `exists` · `copy` · `move` · `get_info` |
| `filesystem_json` | `read` · `write` · `get_value` · `set_value` |
| `filesystem_search` | `find_files` · `grep` · `find_and_replace` |

## 资源 · Resources

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `resource_manage` | `create` · `import` · `copy` · `move` · `delete` · `reload` |
| `resource_query` | `list` · `search` · `get_info` · `get_dependencies` |
| `resource_texture` | `get_info` · `list_all` · `assign_to_node` |

## 调试 · Debug

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `debug_class_db` | `get_class_list` · `get_class_info` · `get_class_methods` · `get_class_properties` · `get_class_signals` · `get_inheriters` · `class_exists` |
| `debug_log` | `print` · `warning` · `error` · `rich` |
| `debug_performance` | `get_fps` · `get_memory` · `get_monitors` · `get_render_info` |
| `debug_profiler` | `start` · `stop` · `is_active` |

## 动画 · Animation

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `animation_animation` | `create` · `delete` · `duplicate` · `rename` · `get_info` · `set_length` · `set_loop` |
| `animation_animation_tree` | `create` · `get` · `set_active` · `set_root` · `set_player` · `set_parameter` · `get_parameters` |
| `animation_blend_space` | `add_point` · `remove_point` · `set_blend_mode` · `get_points` · `set_min_max` · `set_snap` · `triangulate` |
| `animation_blend_tree` | `add_node` · `remove_node` · `connect` · `disconnect` · `set_position` · `list_nodes` · `set_node_parameter` |
| `animation_player` | `list` · `play` · `stop` · `pause` · `seek` · `get_current` · `set_speed` |
| `animation_state_machine` | `add_state` · `remove_state` · `add_transition` · `remove_transition` · `set_start` · `set_end` · `list_states` · `list_transitions` · `travel` · `get_current` |
| `animation_track` | `list` · `add_property_track` · `add_method_track` · `remove_track` · `add_key` · `remove_key` |
| `animation_tween` | `create` · `property` · `method` · `callback` · `info` |

## 几何体 · Geometry

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `geometry_csg` | `create` · `get_info` · `set_operation` · `set_material` · `set_size` · `set_use_collision` · `bake_mesh` · `list` |
| `geometry_gridmap` | `create` · `get_info` · `set_mesh_library` · `get_cell` · `set_cell` · `erase_cell` · `clear` · `get_used_cells` · `get_used_cells_by_item` · `get_meshes` · `set_cell_size` |
| `geometry_multimesh` | `create` · `get_info` · `set_mesh` · `set_instance_count` · `set_transform` · `set_color` · `set_custom_data` · `set_visible_count` · `populate_random` · `clear` |

## 物理 · Physics

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `physics_collision_shape` | `create` · `get_info` · `set_shape` · `set_disabled` · `create_box` · `create_sphere` · `create_capsule` · `create_cylinder` · `create_polygon` · `set_size` · `make_convex_from_siblings` |
| `physics_physics_body` | `create` · `get_info` · `set_mode` · `set_mass` · `set_gravity_scale` · `freeze` |
| `physics_physics_joint` | `create` · `get_info` · `set_nodes` · `set_param` · `get_param` |
| `physics_physics_query` | `raycast` · `shape_cast` · `point_check` · `intersect_shape` · `get_rest_info` · `list_bodies_in_area` |

## 导航 · Navigation

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `navigation_manage` | `create_region` · `create_agent` · `set_rect_polygon` · `configure` · `bake` · `get_map_info` · `list_regions` · `list_agents` · `get_path` · `set_agent_target` · `get_agent_info` · `set_region_enabled` · `set_agent_enabled` |

## 音频 · Audio

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `audio_bus` | `list` · `get_info` · `add` · `remove` · `set_volume` · `set_mute` · `set_solo` · `set_bypass` · `add_effect` · `remove_effect` · `get_effect` · `set_effect_enabled` · `set_send` · `save_layout` |
| `audio_player` | `list` · `get_info` · `play` · `stop` · `pause` · `seek` · `set_volume` · `set_pitch` · `set_bus` · `set_stream` · `create` · `configure` |

## 瓦片地图 · TileMap

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `tilemap_cells` | `set_cell` · `set_cells` · `get_cell` · `erase` · `clear` · `fill_rect` · `get_used` · `get_info` · `get_used_rect` |
| `tilemap_tileset` | `info` · `create_atlas` · `add_tile` · `list_tiles` · `list_sources` · `get_source` · `get_tile_data` |

## 粒子 · Particle

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `particles_manage` | `create` · `set_preset` · `configure` · `list_presets` · `get_info` · `restart` · `set_draw_order` · `convert_to_cpu` |
| `particles_material` | `create` · `get_info` · `set_direction` · `set_spread` · `set_gravity` · `set_velocity` · `set_angular_velocity` · `set_orbit_velocity` · `set_linear_accel` · `set_radial_accel` · `set_tangential_accel` · `set_damping` · `set_scale` · `set_color` · `set_color_ramp` · `set_emission_shape` · `set_emission_sphere` · `set_emission_box` |

## 着色器 · Shader

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `shader_apply` | `apply` · `set_param` · `get_param` · `list_presets` · `apply_preset` · `create` · `get_info` · `set_shader` · `list_params` · `assign_to_node` |
| `shader_manage` | `create` · `read` · `write` · `validate` · `get_info` · `get_uniforms` · `set_default` |

## 材质 · Material

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `material_material` | `create` · `get_info` · `set_property` · `get_property` · `list_properties` · `assign_to_node` · `duplicate` · `save` |
| `material_mesh` | `get_info` · `list_surfaces` · `get_surface_material` · `set_surface_material` · `create_primitive` · `get_aabb` |

## 灯光 · Lighting

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `lighting_environment` | `create` · `get_info` · `set_background` · `set_background_color` · `set_ambient` · `set_fog` · `set_glow` · `set_ssao` · `set_ssr` · `set_sdfgi` · `set_tonemap` · `set_adjustments` |
| `lighting_light` | `create` · `get_info` · `set_color` · `set_energy` · `set_shadow` · `set_range` · `set_angle` · `set_bake_mode` · `list` |
| `lighting_sky` | `create` · `get_info` · `set_procedural` · `set_physical` · `set_panorama` · `set_radiance_size` · `set_process_mode` |

## 用户界面 · UI

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `ui_control` | `get_layout` · `set_anchor` · `set_anchor_preset` · `set_margins` · `set_size_flags` · `set_min_size` · `set_focus_mode` · `set_mouse_filter` · `arrange` |
| `ui_theme` | `create` · `get_info` · `set_color` · `get_color` · `set_constant` · `get_constant` · `set_font` · `set_font_size` · `set_stylebox` · `clear_item` · `copy_default` · `assign_to_node` |

## 知识库 · Knowledge

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `knowledge_get` | `get` |

## 帮助 · Help

| 工具 / Tool | 动作 / Actions |
| --- | --- |
| `help_get` | `index` · `category` · `tool` |
