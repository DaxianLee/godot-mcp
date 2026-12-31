"""Stateful MCP requests. Each suite owns its scenes and runs in an isolated editor."""
import base64
import math
import time


def wait_for(fn, timeout=4):
    start = time.monotonic()
    while time.monotonic() - start < timeout:
        if fn():
            return True
        time.sleep(0.08)
    return False


def files(s):
    d, f, j, find = ("filesystem_" + key for key in ("directory", "file", "json", "search"))
    folder = "res://scratch"
    a, b, c, doc = [folder + "/" + n for n in ("a.txt", "b.txt", "c.txt", "test.json")]
    s.many(d, "create exists", path=folder)
    s(f, "write", path=a, content="alpha")
    s(f, "append", path=a, content=" beta")
    s.check(s(f, "read", path=a).get("content") == "alpha beta", "append/read mismatch")
    s.many(f, "exists get_info", path=a)
    s(f, "copy", source=a, dest=b)
    s(f, "move", source=b, dest=c)
    s.many(d, "list get_files", path=folder, filter="*.txt", recursive=True)
    s(find, "find_files", pattern="*.txt", path=folder)
    s(find, "grep", pattern="alpha", path=folder, filter="*.txt")
    s(find, "find_and_replace", find="alpha", replace="gamma", path=folder, filter="*.txt")
    s.check((s.project / "scratch/c.txt").read_text() == "gamma beta", "replacement missing")
    s(j, "write", path=doc, data={"option": 1})
    s(j, "set_value", path=doc, key="option", value=3)
    s.check(s(j, "get_value", path=doc, key="option").get("value") == 3, "JSON persistence")
    s(j, "read", path=doc)
    for p in (a, c, doc):
        s(f, "delete", path=p)
    # The file operations above start asynchronous editor scans. Keep the
    # directory present until the editor has finished walking it.
    pending = s.project / ".wait-for-scan"
    pending.touch()
    if not wait_for(lambda: not pending.exists(), 10):
        raise TimeoutError("The editor did not finish scanning the temporary directory")
    s(d, "delete", path=folder)
    s.check(not (s.project / "scratch").exists(), "test directory remains")


def project(s):
    info, cfg, inp, auto = ("project_" + key for key in ("info", "settings", "input", "autoload"))
    s.many(info, "get_info get_features get_export_presets")
    setting = "mcp_fixture/test"
    s(cfg, "set", setting=setting, value=13)
    s.check(s(info, "get_settings", setting=setting).get("value") == 13, "setting not saved")
    s(cfg, "list_category", category="mcp_fixture")
    s(cfg, "reset", setting=setting)
    if not s.reference:
        s.reject(info, "get_settings", setting=setting)
        ticks = "physics/common/physics_ticks_per_second"
        default = s(info, "get_settings", setting=ticks)["value"]
        s(cfg, "set", setting=ticks, value=default + 1)
        actual = s(info, "get_settings", setting=ticks).get("value")
        s.check(isinstance(actual, int) and actual == default + 1, "lost integer setting type", (cfg, "set"))
        s(cfg, "reset", setting=ticks)
        s.check(s(info, "get_settings", setting=ticks).get("value") == default, "built-in setting removed", (cfg, "reset"))
        color = "rendering/environment/defaults/default_clear_color"
        s(cfg, "set", setting=color, value=dict(r=0.5, g=0.25, b=0.5, a=1))
        s.check("environment/defaults/default_clear_color=Color(" in (s.project / "project.godot").read_text(),
                "clear color was not saved as a Color")
        s(cfg, "reset", setting=color)
    s(inp, "add_action", name="probe")
    s(inp, "add_binding", name="probe", type="key", key="Space")
    s(inp, "list_actions")
    s.check("space" in str(s(inp, "get_action", name="probe")).lower(), "key not bound")
    s(inp, "remove_binding", name="probe", index=0)
    s(inp, "remove_action", name="probe")
    s(auto, "add", name="First", path="res://fixture.gd")
    s(auto, "add", name="Second", path="res://fixture.gd")
    s(auto, "reorder", name="Second", index=0)
    s.check(s(auto, "list").get("autoloads", [{}])[0].get("name") == "Second", "autoload order", (auto, "reorder"))
    for name in ("Second", "First"):
        s(auto, "remove", name=name)


def resources(s):
    s.new("Assets")
    s.node("Sprite", "Sprite2D")
    q, m, t = ("resource_" + k for k in ("query", "manage", "texture"))
    logo = "res://logo.png"
    s(q, "list", path="res://")
    s(q, "search", pattern="*logo*")
    s.many(q, "get_info get_dependencies", path="res://mat.tres")
    s(m, "import", path=logo)
    s(t, "list_all")
    s(t, "get_info", path=logo)
    assigned = s(t, "assign_to_node", node_path="Sprite", texture_path=logo, property="texture")
    if not s.reference:
        s.check(assigned.get("texture_size") == {"width": 512, "height": 512}, "wrong source texture size")
        _texture_layout(s, logo)
    a, b, c = ["res://asset" + k + ".tres" for k in "123"]
    s(m, "create", type="Gradient", path=a)
    s(m, "reload", path=a)
    s(m, "copy", source=a, dest=b)
    s(m, "move", source=b, dest=c)
    s.check((s.project / "asset3.tres").exists(), "move lost destination")
    for path in (a, c):
        s(m, "delete", path=path)
    s("scene_management", "save")
    s.check("logo.png" in (s.project / "Assets.tscn").read_text(), "texture assignment not saved")
    if not s.reference:
        s.new("RootSprite", "Sprite2D")
        info = s(t, "assign_to_node", node_path=".", texture_path=logo).get("sprite_info", {})
        s.check(info.get("scene", {}).get("name") == "RootSprite" and "parent" not in info,
                "scene root should not expose the editor viewport as a parent")


def _texture_layout(s, logo):
    def assign(path, prop="texture"):
        return s("resource_texture", "assign_to_node", node_path=path, texture_path=logo, property=prop)

    def xy(value, x, y):
        return all(math.isclose(value.get(k, math.inf), n, abs_tol=0.001) for k, n in (("x", x), ("y", y)))

    s.node("Mirror", "Node2D")
    s.node("Frame", "Sprite2D", "Mirror")
    s("node_transform", "set_position", path="Mirror", x=300, y=100)
    s("node_transform", "set_scale", path="Mirror", x=-2, y=3)
    path = "Mirror/Frame"
    s("node_transform", "set_position", path=path, x=10, y=20)
    s("node_transform", "set_rotation_degrees", path=path, degrees=90)
    for key, value in (("hframes", 2), ("centered", False), ("offset", {"x": 4, "y": 8})):
        s("node_property", "set", path=path, property=key, value=value)
    info = assign(path).get("sprite_info", {})
    box = info.get("bounds", {})
    # A 256 x 512 frame rotates 90 degrees before the parent's reflection and scaling.
    s.check(xy(box.get("top_left", {}), 296, 172) and xy(box.get("size", {}), 1024, 768),
            f"wrong transformed sprite bounds: {box}")
    size = info.get("display_size", {})
    s.check(math.isclose(size.get("width", 0), 768, abs_tol=0.001) and
            math.isclose(size.get("height", 0), 1024, abs_tol=0.001), f"wrong frame size: {size}")
    s.check(info.get("parent", {}).get("path") == "Mirror", "missing scene-relative parent")
    s.check(info.get("viewport_size") == {"width": 480, "height": 320}, "wrong project viewport")
    for action, expected in (("undo", None), ("redo", logo)):
        s("editor_undo_redo", action)
        value = s("node_property", "get", path=path, property="texture")
        s.check(value.get("value", "missing") == expected, f"{action} did not restore texture",
                ("editor_undo_redo", action))
    s.node("Icon", "TextureRect")
    s("node_property", "set", path="Icon", property="expand_mode", value=1)
    s("node_property", "set", path="Icon", property="size", value={"x": 96, "y": 48})
    ui = assign("Icon").get("sprite_info", {})
    s.check(xy(ui.get("bounds", {}).get("size", {}), 96, 48) and "anchors" in ui,
            "TextureRect should report control bounds")
    s.node("Billboard", "Sprite3D")
    world = assign("Billboard").get("sprite_info", {})
    s.check("z" in world.get("global_position", {}) and world.get("pixel_size", 0) > 0
            and "bounds" not in world, "Sprite3D should report 3D coordinates")
    s.node("Badge", "Button")
    s.check("sprite_info" not in assign("Badge", "icon"), "unexpected layout for a button icon")
    for prop in ("position", "material"):
        s.reject("resource_texture", "assign_to_node", node_path="Sprite", texture_path=logo, property=prop)


def scripts(s):
    s.new("Scripts")
    s.node("Target")
    m, edit, tabs, a = ("script_" + k for k in ("manage", "edit", "open", "attach"))
    path = "res://actions.gd"
    s(m, "create", path=path, content="extends Node\n")
    s(m, "write", path=path, content="extends Node\n\nvar ready_flag = true\n")
    s(edit, "add_signal", name="raised", params=["amount"], path=path)
    s(edit, "add_variable", name="total", type="int", value="1", path=path)
    s(edit, "add_export", name="limit", type="int", value="3", path=path)
    s(edit, "add_function", name="increment", params=["amount"], body="total += amount", path=path)
    s.check("increment" in str(s(edit, "get_functions", path=path)), "missing function")
    s.check("total" in str(s(edit, "get_variables", path=path)), "missing variable")
    s(edit, "remove_function", name="increment", path=path)
    s.check("increment" not in str(s(m, "read", path=path)), "function not removed")
    s.many(m, "get_info validate", path=path)
    s(a, "attach", node_path="Target", script_path=path)
    s.check(path in str(s(a, "get_attached", node_path="Target")), "missing script")
    s(a, "detach", node_path="Target")
    s(a, "create_and_attach", node_path="Target", script_path="res://attached.gd", extends="Node")
    s(tabs, "open", path=path)
    s(tabs, "open_at_line", path=path, line=2)
    time.sleep(0.2)
    s.check(path in str(s(tabs, "get_open_scripts")), "no open tab")
    s(tabs, "close", path=path)
    time.sleep(0.2)
    s.check(path not in str(s(tabs, "get_open_scripts")), "tab not closed", ("script_open", "close"))
    s(m, "delete", path=path)
    s("scene_management", "save")


def nodes(s):
    s.new("Nodes")
    l, q, h, p, v, x, g, sig, call, meta, proc, phy = (
        "node_" + k for k in "lifecycle query hierarchy property visibility transform group signal call metadata process physics".split())
    s.node("Box", "Node2D")
    s.node("Other")
    s.node("Target", "Label")
    s.node("Body", "RigidBody2D")
    s(l, "duplicate", path="Box", new_name="Clone")
    s(l, "instantiate", parent_path=".", name="Spawned", scene_path="res://unit.tscn")
    s(l, "request_ready", path="Box")
    s(l, "delete", path="Spawned")
    s.node("Old")
    s.node("New")
    s(l, "replace", path="Old", new_node_path="New")
    if not s.reference:
        s.check("'Old'" not in str(s(q, "get_children", path=".")), "old node still present")
    s(q, "find_by_type", type="Node2D")
    s(q, "find_by_name", pattern="Box")
    s(q, "find_children", path=".", pattern="B*", recursive=True)
    s.many(q, "get_info get_properties get_children tree_string", path="Box")
    s(q, "get_path_to", from_path="Box", to_path="Other")
    s(h, "reorder", path="Box", index=1)
    s.many(h, "move_up move_down move_to_front move_to_back", path="Box")
    s(h, "reparent", path="Clone", new_parent="Other")
    s(q, "find_parent", path="Other/Clone", pattern="Other")
    s(h, "set_owner", path="Other/Clone", owner_path=".")
    s(h, "get_owner", path="Other/Clone")
    s(p, "set", path="Target", property="text", value="hello")
    s.check(s(p, "get", path="Target", property="text").get("value") == "hello", "property not set")
    s(p, "list", path="Target", filter="text")
    s.many(p, "revert reset", path="Target", property="text")
    s.check(s(p, "get", path="Target", property="text").get("value") == "", "reset failed")
    s(x, "set_position", path="Box", x=2, y=3)
    s(x, "move", path="Box", x=1, y=2)
    s(x, "set_rotation", path="Box", radians=0.5)
    s(x, "set_rotation_degrees", path="Box", degrees=32)
    s(x, "rotate", path="Box", radians=0.1)
    s(x, "look_at", path="Box", x=42, y=5)
    s(x, "set_scale", path="Box", x=2, y=2)
    s(x, "set_transform", path="Box", x=5, y=6, rotation=0.4, scale_x=1, scale_y=1)
    s.many(x, "get_transform reset", path="Box")
    s.many(v, "hide show toggle is_visible show", path="Box")
    s(v, "set_z_index", path="Box", z_index=2)
    s(v, "set_layer", path="Box", layer=3)
    s.many(v, "set_z_relative set_y_sort", path="Box", enabled=True)
    s.many(v, "set_modulate set_self_modulate", path="Box", color=dict(r=1, g=0.5, b=0.2, a=1))
    s.check(s(p, "get", path="Box", property="visibility_layer").get("value") == 3, "layer unchanged")
    s(meta, "set", path="Box", key="score", value=18)
    s.many(meta, "list has get remove", path="Box", key="score")
    s.many(call, "has_method call call_deferred propagate_call", path="Box", method="show")
    s(call, "get_method_list", path="Box", filter="show")
    s.many(proc, "set_process set_input set_unhandled_input set_unhandled_key_input set_shortcut_input", path="Box", enabled=True)
    s(proc, "set_process_mode", path="Box", mode="always")
    s.many(proc, "set_process_priority set_physics_priority", path="Box", priority=2)
    s(proc, "get_status", path="Box")
    s(g, "add", path="Box", group="testers")
    s.many(g, "list is_in", path="Box", group="testers")
    s.many(g, "get_first count get_nodes", group="testers")
    s(g, "call_group", group="testers", method="hide")
    s(g, "set_group", group="testers", property="visible", value=True)
    s(g, "notify_group", group="testers", notification=7777)
    s(g, "remove", path="Box", group="testers")
    conn = dict(source_path="Box", target_path="Target", signal_name="renamed", method="hide")
    s(sig, "list", path="Box")
    s.many(sig, "has get_info", path="Box", signal_name="renamed")
    s.many(sig, "connect is_connected", **conn)
    s(sig, "get_connections", path="Box", signal_name="renamed")
    s(sig, "get_incoming", path="Target")
    s(sig, "list_all_connections")
    s(sig, "emit", path="Box", signal_name="renamed")
    if not s.reference:
        s.check(s(p, "get", path="Target", property="visible").get("value") is False, "signal did not fire")
    s.many(sig, "disconnect connect", **conn)
    s(sig, "disconnect_all", path="Box", signal_name="renamed")
    s.many(sig, "add_user_signal remove_user_signal", path="Box", signal_name="fixture_signal")
    s.many(phy, "set_collision_layer set_collision_mask add_collision_layer add_collision_mask remove_collision_layer remove_collision_mask", path="Body", layer=2)
    s(phy, "get_collision_info", path="Body")
    s(phy, "set_physics_process", path="Body", enabled=True)
    s.many(phy, "apply_impulse apply_force set_linear_velocity", path="Body", x=2, y=5)
    s.many(phy, "apply_torque set_angular_velocity", path="Body", value=0.5)
    s("scene_management", "save")


def content(s):
    s.new("Content")
    s("help_get", "index")
    s("help_get", "tool", tool="scene_management")
    s("help_get", "category", category="node")
    s("knowledge_get", "get", topic="index")
    s("builder_tree", "tree", tree={"type": "Control", "name": "Menu", "children": [
        {"type": "Label", "name": "Caption", "properties": {"text": "Demo"}}]})
    s("composite_ui", "ui", template="dialog", parent="Menu", args={"title": "Test"})
    s("composite_theme", "theme", theme_action="list_presets")
    if not s.reference:
        s("composite_theme", "theme", theme_action="create", preset="dark", save_to="res://brand.tres")
        s.check((s.project / "brand.tres").is_file(), "missing theme file")
        s("composite_theme", "theme", theme_action="apply", node_path="Menu", preset="high_contrast")
    s("validate_scene", "validate")
    s("refactor_batch", "list_types")
    s("refactor_batch", "find_by_type", type="Label")
    s("refactor_batch", "set_property", type="Label", property="text", value="updated")
    s("qa_check", "run", assertions=[dict(kind="property_equals", path="Menu/Caption",
                                        property="text", value="updated")])
    s("scene_management", "save")
    s("refactor_deps", "references", path="res://logo.png")
    s("refactor_deps", "dependencies", path="res://Content.tscn")
    s("refactor_deps", "broken")


def art(s):
    s.new("Art")
    s.node("Sprite", "Sprite2D")
    m, a = "shader_manage", "shader_apply"
    shader, mat = "res://fx.gdshader", "res://fx.tres"
    code = "shader_type canvas_item;\nuniform float amount = 0.5;\nvoid fragment(){COLOR.a *= amount;}\n"
    s(m, "create", type="canvas_item", path=shader)
    s(m, "write", path=shader, code=code)
    s.many(m, "read validate get_info get_uniforms", path=shader)
    s(m, "set_default", path=shader, uniform="amount", value=0.75)
    s(a, "create", shader_path=shader, save_path=mat)
    s(a, "set_shader", path=mat, shader_path=shader)
    s.many(a, "get_info list_params", path=mat)
    s(a, "assign_to_node", material_path=mat, node_path="Sprite")
    if not s.reference:
        s(a, "set_param", node_path="Sprite", param="amount", value=0.3)
        s.check("shader_parameter/amount = 0.3" in (s.project / "fx.tres").read_text(), "shader edit lost")
        s.reject(a, "create", shader_path=shader)
    s(a, "apply", node_path="Sprite", shader_path=shader)
    s(a, "set_param", node_path="Sprite", param="amount", value=0.25)
    s.check(s(a, "get_param", node_path="Sprite", param="amount").get("value") == 0.25, "shader parameter unchanged")
    presets = s(a, "list_presets").get("presets", [])
    s(a, "apply_preset", node_path="Sprite", preset=presets[0] if presets else "grayscale", save_to="res://preset.gdshader")
    p, m = "particles_manage", "particles_material"
    s(p, "list_presets")
    s(p, "create", dim="2d", name="Dust", parent_path=".")
    target = {"node_path": "Dust"}
    s(p, "set_preset", preset="fire", **target)
    s(p, "configure", props={"amount": 24}, **target)
    s(p, "set_draw_order", draw_order="lifetime", **target)
    s.many(p, "get_info restart", **target)
    s(m, "create", **target)
    s(m, "set_direction", direction=dict(x=1, y=0, z=0), **target)
    s(m, "set_gravity", gravity=dict(x=0, y=1, z=0), **target)
    s(m, "set_spread", spread=10, **target)
    s.many(m, "set_velocity set_angular_velocity set_orbit_velocity set_linear_accel set_radial_accel set_tangential_accel set_damping set_scale",
           min=0.25, max=0.75, **target)
    color = dict(r=1, g=0.2, b=0.3, a=1)
    s(m, "set_color", color=color, **target)
    s(m, "set_color_ramp", colors=[color, dict(color, a=0)], **target)
    s(m, "set_emission_shape", shape="point", **target)
    s(m, "set_emission_sphere", radius=5, **target)
    s(m, "set_emission_box", extents=dict(x=5, y=3, z=1), **target)
    s(m, "get_info", **target)
    s(p, "convert_to_cpu", **target)
    s("scene_management", "save")


def maps(s):
    s.new("Maps", "Node2D")
    s.node("Map", "TileMapLayer")
    t, c = "tilemap_tileset", "tilemap_cells"
    target = {"node_path": "Map"}
    s(t, "create_atlas", texture_path="res://logo.png", region_size=[64, 64], auto_tiles=False, **target)
    s(t, "add_tile", source_id=0, atlas_coords=[0, 0], **target)
    s.many(t, "info list_sources get_source list_tiles get_tile_data", source_id=0, atlas_coords=[0, 0], **target)
    cell = dict(coords=[2, 3], source_id=0, atlas_coords=[0, 0])
    s(c, "set_cell", **cell, **target)
    s.check(s(c, "get_cell", coords=[2, 3], **target).get("source_id") == 0, "tile was not set")
    s(c, "erase", coords=[2, 3], **target)
    s(c, "set_cells", cells=[cell], **target)
    s(c, "fill_rect", rect=[0, 0, 2, 2], source_id=0, atlas_coords=[0, 0], **target)
    s.many(c, "get_used get_used_rect get_info clear", **target)
    n = "navigation_manage"
    s(n, "create_region", dim="2d", name="Area", parent_path=".")
    s(n, "create_agent", dim="2d", name="Agent", parent_path=".")
    s(n, "set_rect_polygon", node_path="Area", rect=[0, 0, 512, 512])
    s(n, "configure", node_path="Agent", props={"radius": 8})
    s(n, "bake", node_path="Area")
    time.sleep(0.2)
    s.many(n, "get_map_info list_regions list_agents", dim="2d")
    s(n, "get_path", dim="2d", **{"from": {"x": 40, "y": 40}, "to": {"x": 120, "y": 120}})
    s(n, "set_agent_target", node_path="Agent", target={"x": 90, "y": 80})
    s(n, "get_agent_info", node_path="Agent")
    s(n, "set_agent_enabled", node_path="Agent", enabled=True)
    s(n, "set_region_enabled", node_path="Area", enabled=True)
    s("scene_management", "save")


def audio(s):
    s.new("Sound")
    b, p = "audio_bus", "audio_player"
    s(b, "list")
    s(b, "add", name="Effects")
    bus = {"bus_index": 1}
    s(b, "set_volume", volume_db=-6, **bus)
    s(b, "set_mute", mute=True, **bus)
    s(b, "set_solo", solo=False, **bus)
    s(b, "set_bypass", bypass=True, **bus)
    s(b, "set_send", send="Master", **bus)
    s(b, "add_effect", effect="AudioEffectAmplify", **bus)
    s(b, "set_effect_enabled", effect_index=0, enabled=False, **bus)
    s.many(b, "get_effect remove_effect", effect_index=0, **bus)
    s(b, "get_info", **bus)
    s(b, "save_layout", path="res://layout.tres")
    s(p, "create", name="Soundtrack", parent_path=".", dim="2d")
    args = {"node_path": "Soundtrack"}
    s(p, "set_stream", stream_path="res://tone.wav", **args)
    s(p, "configure", props={"pitch_scale": 1.1}, **args)
    s(p, "list")
    s(p, "set_bus", bus="Effects", **args)
    s(p, "set_volume", volume_db=-20, **args)
    s(p, "set_pitch", pitch_scale=1.25, **args)
    s(p, "play", **args)
    s(p, "seek", position=0.02, **args)
    s(p, "pause", paused=True, **args)
    s.many(p, "get_info stop", **args)
    s(b, "remove", **bus)


def animation(s):
    s.new("Animation", "Node2D")
    s.node("Sprite", "Sprite2D")
    s.node("Player", "AnimationPlayer")
    clip, track, player, tween, tree, state, blend, graph = ("animation_" + k for k in
        "animation track player tween animation_tree state_machine blend_space blend_tree".split())
    a = {"path": "Player", "name": "Walk"}
    s(clip, "create", **a)
    s(clip, "set_length", length=2.5, **a)
    s(clip, "set_loop", loop=True, **a)
    s(clip, "duplicate", new_name="Copy", **a)
    s(clip, "rename", path="Player", name="Copy", new_name="Idle")
    args = {"path": "Player", "animation": "Walk"}
    s(track, "add_property_track", node_path="Sprite:position", **args)
    s(track, "add_key", track=0, time=0.1, value={"x": 2, "y": 3}, **args)
    s(track, "add_method_track", node_path="Sprite", **args)
    s(track, "list", **args)
    s(clip, "get_info", **a)
    s(player, "list", path="Player")
    s(player, "play", **args)
    s(player, "set_speed", path="Player", speed=0.5)
    s(player, "seek", path="Player", time=0.1)
    s.many(player, "get_current pause stop", path="Player")
    s(track, "remove_key", track=0, key=0, **args)
    s(track, "remove_track", track=1, **args)
    s(track, "remove_track", track=0, **args)
    s(tween, "info")
    s(tween, "create", path="Sprite", steps=[
        dict(action="callback", method="hide"),
        dict(action="property", property="rotation", final_value=0.4, duration=0.1)])
    def sprite(prop):
        return s("node_property", "get", path="Sprite", property=prop).get("value")
    time.sleep(0.3)
    s.check(sprite("visible") is False and abs(sprite("rotation") - 0.4) < 0.001,
            "tween sequence did not run", (tween, "create"))
    s("node_visibility", "show", path="Sprite")
    s(tween, "property", path="Sprite", property="rotation", final_value=0.6, duration=0.1,
      ease="OUT", trans="QUAD", delay=0.02)
    time.sleep(0.3)
    s.check(abs(sprite("rotation") - 0.6) < 0.001, "tween property unchanged", (tween, "property"))
    s(tween, "method", path="Sprite", method="set_rotation", initial_value=0.0, final_value=0.2, duration=0.1)
    time.sleep(0.3)
    s.check(abs(sprite("rotation") - 0.2) < 0.001, "tween method did not run", (tween, "method"))
    s(tween, "callback", path="Sprite", method="hide", delay=0.05)
    time.sleep(0.3)
    s.check(sprite("visible") is False, "tween callback did not run", (tween, "callback"))
    s.reject(tween, "create", path="Sprite", steps=[])
    s.reject(tween, "property", path="Sprite", property="rotation", final_value=1, ease="BAD")
    if not s.reference:
        s(tree, "create", path=".", name="Tree", root_type="state_machine")
        t = {"path": "Tree"}
        s(tree, "set_player", player="Player", **t)
        s(tree, "get", **t)
        for name in ("Walk", "Idle"):
            s(state, "add_state", state=name, animation=name, **t)
        edge = {"from": "Walk", "to": "Idle"}
        s(state, "add_transition", **edge, **t)
        s(state, "set_start", state="Walk", **t)
        s(state, "set_end", state="Idle", **t)
        s.check("Walk" in str(s(state, "list_states", **t)), "state missing")
        edges = str(s(state, "list_transitions", **t))
        s.check("Start" in edges and "End" in edges, "entry or exit missing")
        s(tree, "set_active", active=True, **t)
        s(state, "travel", state="Idle", **t)
        s(state, "get_current", **t)
        s(tree, "set_active", active=False, **t)
        s(state, "remove_transition", **edge, **t)
        s(state, "remove_state", state="Idle", **t)
        s(tree, "set_root", root_type="blend_space_2d", **t)
        for x, y in ((0, 0), (0, 1), (1, 0)):
            s(blend, "add_point", position=dict(x=x, y=y), animation="Walk", **t)
        s(blend, "set_blend_mode", blend_mode="discrete", **t)
        s(blend, "set_snap", snap=0.2, **t)
        s(blend, "set_min_max", min_x=-1, max_x=2, min_y=-1, max_y=2, **t)
        s.many(blend, "get_points triangulate", **t)
        s(tree, "get_parameters", **t)
        s(tree, "set_parameter", parameter="parameters/blend_position", value=dict(x=0.1, y=0.4), **t)
        s(blend, "remove_point", point_index=2, **t)
        s(tree, "set_root", root_type="blend_tree", **t)
        s(graph, "add_node", name="Clip", type="animation", animation="Walk", **t)
        s(graph, "set_position", name="Clip", position=dict(x=25, y=90), **t)
        s(graph, "set_node_parameter", name="Clip", parameter="animation", value="Idle", **t)
        s(graph, "connect", to="output", port=0, **{"from": "Clip"}, **t)
        s(graph, "list_nodes", **t)
        s(graph, "disconnect", to="output", port=0, **t)
        s(graph, "remove_node", name="Clip", **t)
    s(clip, "delete", name="Idle", path="Player")
    s("scene_management", "save")


def geometry(s):
    if s.reference:
        return
    s.new("Geometry", "Node3D")
    c, g, m = "geometry_csg", "geometry_gridmap", "geometry_multimesh"
    s(c, "create", type="csg_box_3d", name="Box", parent=".")
    s(c, "list")
    s(c, "set_operation", path="Box", operation="union")
    s(c, "set_material", path="Box", material="res://mat.tres")
    s(c, "set_size", path="Box", size=dict(x=2, y=3, z=4))
    s(c, "set_use_collision", path="Box", use_collision=True)
    time.sleep(0.15)
    s.many(c, "get_info bake_mesh", path="Box")
    s(g, "create", name="Grid", parent=".")
    s(g, "set_mesh_library", path="Grid", library="res://lib.tres")
    s(g, "set_cell_size", path="Grid", cell_size=dict(x=1, y=2, z=1))
    cell = dict(path="Grid", x=1, y=2, z=1)
    s(g, "set_cell", item=0, **cell)
    s.check(s(g, "get_cell", **cell).get("item") == 0, "missing GridMap item")
    s.many(g, "get_info get_used_cells get_used_cells_by_item get_meshes", path="Grid", item=0)
    s(g, "erase_cell", **cell)
    s(g, "clear", path="Grid")
    s(m, "create", parent=".", name="Batch")
    b = dict(path="Batch")
    s(m, "set_mesh", mesh="res://mesh.tres", **b)
    s(m, "set_instance_count", count=4, use_colors=True, use_custom_data=True, **b)
    s(m, "set_transform", index=1, position=dict(x=3, y=0, z=2), **b)
    color = dict(r=0.1, g=1, b=0.3, a=1)
    s(m, "set_color", index=1, color=color, **b)
    s(m, "set_custom_data", index=1, custom_data=color, **b)
    s(m, "set_visible_count", count=3, **b)
    s(m, "populate_random", count=5, bounds=dict(x=4, y=2, z=8), **b)
    s.check(s(m, "get_info", **b)["visible_instance_count"] == 3, "lost visible limit on growth")
    s(m, "set_instance_count", count=2, use_colors=True, use_custom_data=True, **b)
    s.check(s(m, "get_info", **b)["visible_instance_count"] == 2, "visible limit exceeds resized buffer")
    s.reject(m, "set_visible_count", count=3, **b)
    s.reject(m, "set_visible_count", count=-2, **b)
    s.reject(m, "populate_random", count=-1, **b)
    s(m, "populate_random", count=1, **b)
    s.check(s(m, "get_info", **b)["visible_instance_count"] == 1, "random fill left a stale limit")
    s(m, "clear", **b)
    empty = s(m, "get_info", **b)
    s.check(empty["instance_count"] == 0 and empty["visible_instance_count"] == -1, "invalid cleared MultiMesh")
    s("scene_management", "save")


def physics(s):
    if s.reference:
        return
    s.new("Physics")
    b, c, j, q = ("physics_" + k for k in ("physics_body", "collision_shape", "physics_joint", "physics_query"))
    for kind, name in (("rigid_body_3d", "Body"), ("static_body_2d", "Pin"),
                       ("rigid_body_2d", "Object"), ("area_2d", "Area")):
        s(b, "create", type=kind, name=name, parent=".")
    s(b, "set_mode", path="Body", mode="kinematic")
    s(b, "set_mass", path="Body", mass=2.5)
    s(b, "set_gravity_scale", path="Body", gravity_scale=0.5)
    s(b, "freeze", path="Body", frozen=False)
    s.check(s(b, "get_info", path="Body").get("mass") == 2.5, "body mass unchanged")
    s(c, "create", parent="Body", name="Hull")
    hull = dict(path="Body/Hull")
    s(c, "set_shape", shape_path="res://shape.tres", **hull)
    s(c, "set_disabled", disabled=False, **hull)
    s(c, "create_box", size=dict(x=1, y=1, z=1), **hull)
    s(c, "set_size", size=dict(x=2, y=2, z=3), **hull)
    s.many(c, "create_sphere create_capsule create_cylinder", radius=0.5, height=2, **hull)
    s("node_lifecycle", "instantiate", parent_path="Body", name="Mesh", scene_path="res://model.tscn")
    s(c, "make_convex_from_siblings", **hull)
    s(c, "get_info", **hull)
    s(c, "create", parent="Object", name="Hit")
    s(c, "create_polygon", path="Object/Hit", points=[dict(x=0, y=0), dict(x=4, y=0), dict(x=0, y=3)])
    s(j, "create", type="pin_joint_2d", parent=".", name="Joint")
    s(j, "set_nodes", path="Joint", node_a="../Pin", node_b="../Object")
    s(j, "set_param", path="Joint", param="softness", value=0.1)
    s(j, "get_param", path="Joint", param="softness")
    s.check(s(j, "get_info", path="Joint")["node_b"] == "../Object", "relative joint path changed")
    s(b, "create", type="static_body_3d", name="Anchor", parent=".")
    s(j, "create", type="hinge_joint_3d", name="Hinge", parent=".")
    s(j, "set_nodes", path="Hinge", node_a="Body", node_b="/root/Physics/Anchor")
    joint = s(j, "get_info", path="Hinge")
    s.check((joint["node_a"], joint["node_b"]) == ("../Body", "../Anchor"), "expected joint-relative body paths")
    s.reject(j, "set_nodes", path="Hinge", node_a="Anchor", node_b="Pin")
    s.reject(j, "set_nodes", path="Hinge", node_a="Anchor", node_b="Missing")
    s.check(s(j, "get_info", path="Hinge") == joint, "invalid body changed the other endpoint")
    for path in ("Joint", "Hinge"):
        s(j, "set_param", path=path, param="angular_limit/lower", value=-0.5)
        value = s(j, "get_param", path=path, param="angular_limit/lower").get("value")
        s.check(value == -0.5, f"angular limit did not round-trip on {path}")
    s(q, "raycast", mode="2d", **{"from": dict(x=1, y=-4), "to": dict(x=1, y=5)})
    s(q, "point_check", mode="2d", point=dict(x=1, y=1))
    s.many(q, "intersect_shape shape_cast get_rest_info", path="Object/Hit", motion=dict(x=1, y=2))
    s(q, "list_bodies_in_area", path="Area")
    s("scene_management", "save")


def surfaces(s):
    if s.reference:
        return
    s.new("Surfaces", "Node3D")
    m, mesh = "material_material", "material_mesh"
    s.node("Cube", "MeshInstance3D")
    s(mesh, "create_primitive", node_path="Cube", type="box", size=dict(x=2, y=1, z=3))
    path = "res://surface.tres"
    s(m, "create", type="StandardMaterial3D", save_path=path)
    s(m, "set_property", path=path, property="roughness", value=0.25)
    s.check(s(m, "get_property", path=path, property="roughness").get("value") == 0.25, "roughness not persisted")
    s.many(m, "list_properties get_info", path=path)
    s(m, "duplicate", path=path, save_path="res://dup.tres")
    s(m, "save", path=path, save_path="res://another.tres")
    s(m, "assign_to_node", material_path=path, node_path="Cube")
    s.check(s(m, "get_property", path="Cube", property="roughness").get("value") == 0.25, "node material missing")
    s(mesh, "set_surface_material", path="Cube", surface=0, material_path="res://dup.tres")
    mat = s(mesh, "get_surface_material", path="Cube", surface=0)
    s.check(mat["material"]["path"] == "res://dup.tres", "surface override not set")
    s.many(mesh, "get_info list_surfaces get_aabb", path="Cube")
    s.reject(mesh, "set_surface_material", path="Cube", surface=5, material_path=path)
    s.reject(m, "create", type="StandardMaterial3D")
    s.reject(m, "duplicate", path=path)
    s.reject(mesh, "create_primitive", type="box")
    s.node("Sphere", "MeshInstance3D")
    s(mesh, "create_primitive", type="sphere", node_path="Sphere", save_path="res://sphere.tres")
    s("scene_management", "save")
    saved = (s.project / "Surfaces.tscn").read_text()
    for field in ("material_override =", "surface_material_override/0 =", "res://sphere.tres"):
        s.check(field in saved, f"missing saved value {field}")


def lighting(s):
    if s.reference:
        return
    s.new("Lighting", "Node3D")
    light, env, sky = "lighting_light", "lighting_environment", "lighting_sky"
    color = dict(r=0.5, g=0.6, b=1, a=1)
    s(light, "create", name="Lamp", parent=".", type="spot_light_3d")
    for key, value in dict(color=color, energy=1.2, shadow=True, range=6, angle=40, bake_mode="static").items():
        s(light, "set_" + key, path="Lamp", **{"enabled" if key == "shadow" else key: value})
    s(light, "get_info", path="Lamp")
    s(light, "list")
    s(env, "create", parent=".")
    e = dict(path="WorldEnvironment")
    s(env, "set_background", mode="color", **e)
    s(env, "set_background_color", color=color, **e)
    s(env, "set_ambient", source="color", energy=0.7, color=color, **e)
    s(env, "set_fog", enabled=True, density=0.03, **e)
    s(env, "set_glow", enabled=True, intensity=0.3, **e)
    s.many(env, "set_ssao set_ssr set_sdfgi", enabled=False, **e)
    s(env, "set_tonemap", mode="aces", **e)
    s(env, "set_adjustments", enabled=True, contrast=1.2, **e)
    s(env, "get_info", **e)
    s(sky, "create", type="procedural", **e)
    s(sky, "set_procedural", sky_top_color=color, **e)
    s(sky, "set_physical", turbidity=3.0, **e)
    s(sky, "set_panorama", texture="res://logo.png", **e)
    s(sky, "set_radiance_size", size=128, **e)
    s(sky, "set_process_mode", mode="automatic", **e)
    s.check(s(sky, "get_info", **e).get("radiance_size") == 128, "wrong radiance size")
    s("scene_management", "save")


def ui(s):
    if s.reference:
        return
    s.new("Forms", "Control")
    s.node("Panel", "VBoxContainer")
    s.node("Caption", "Label", "Panel")
    c, theme = "ui_control", "ui_theme"
    t = dict(path="Panel")
    s(c, "set_anchor", left=0.2, top=0.2, right=0.8, bottom=0.8, **t)
    s(c, "set_anchor_preset", preset="full_rect", **t)
    s(c, "set_margins", left=5, top=6, right=-5, bottom=-6, **t)
    s(c, "set_min_size", width=120, height=60, **t)
    s(c, "set_size_flags", path="Panel/Caption", horizontal=["expand", "fill"], vertical=["fill"])
    s(c, "set_focus_mode", mode="all", **t)
    s(c, "set_mouse_filter", filter="pass", **t)
    s.many(c, "get_layout arrange", **t)
    path = "res://ui.tres"
    s(theme, "create", save_path=path)
    s.reject(theme, "create")
    s(theme, "copy_default", path=path, type="Label")
    args = dict(path=path, type="Label")
    s(theme, "set_color", name="font_color", color=dict(r=0, g=0.5, b=1, a=1), **args)
    s(theme, "get_color", name="font_color", **args)
    s(theme, "set_constant", name="outline_size", value=3, **args)
    s.check(s(theme, "get_constant", name="outline_size", **args).get("value") == 3, "theme edit lost")
    s(theme, "set_font", name="font", font_path="res://font.tres", **args)
    s(theme, "set_font_size", name="font_size", value=21, **args)
    s(theme, "set_stylebox", name="normal", stylebox_type="flat", **args)
    s(theme, "get_info", path=path)
    s(theme, "clear_item", name="font_color", data_type="color", **args)
    s(theme, "assign_to_node", theme_path=path, node_path="Panel")
    s("scene_management", "save")


def editor(s):
    s.new("Editor")
    s.node("Title", "Label")
    status, settings, undo, plugin, inspector, fs = ("editor_" + k for k in
        "status settings undo_redo plugin inspector filesystem".split())
    s(status, "get_info")
    screens = ("2D",) if s.reference else ("3D", "Script", "AssetLib", "2D")
    for screen in screens:
        s(status, "set_main_screen", screen=screen)
        time.sleep(0.2)
        s.check(s(status, "get_main_screen").get("screen") == screen, f"active screen should be {screen}")
    s(status, "set_distraction_free", enabled=True)
    s.check(s(status, "get_distraction_free").get("enabled"), "distraction-free mode unchanged")
    s(status, "set_distraction_free", enabled=False)
    key = "fixture_mcp/test_editor_setting"
    s(settings, "set", setting=key, value=25)
    s.check(s(settings, "get", setting=key).get("value") == 25, "editor setting missing")
    s(settings, "list_category", category="fixture_mcp")
    s(settings, "reset", setting=key)
    if not s.reference:
        s.reject(settings, "get", setting=key)
        interface = s(settings, "list_category", category="interface/editor")["settings"]
        font = next(k for k in interface if k.endswith("/main_font_size"))
        alias = "interface/editor/font_size"
        s(settings, "set", setting=alias, value=interface[font] + 1)
        actual = s(settings, "get", setting=font).get("value")
        s.check(isinstance(actual, int) and actual == interface[font] + 1, "font alias did not update native setting")
        s(settings, "reset", setting=alias)
        s.check(s(settings, "get", setting=font).get("value") == interface[font], "font default not restored")
        for key in (alias, "interface/editor/main_font_size", "interface/editor/fonts/main_font_size"):
            s.check(s(settings, "get", setting=key).get("value") == interface[font], f"unresolved font key: {key}")
    s(plugin, "list")
    if not s.reference:
        s(plugin, "enable", plugin="sample")
        s.check(s(plugin, "is_enabled", plugin="sample").get("enabled"), "sample did not load")
        s(plugin, "disable", plugin="sample")
        s.check(not s(plugin, "is_enabled", plugin="sample").get("enabled"), "sample remains active")
    s("scene_hierarchy", "select", paths=["Title"])
    s.check("Title" in str(s("scene_hierarchy", "get_selected")), "selection not changed")
    s("scene_hierarchy", "get_tree")
    s(inspector, "edit_object", path="Title")
    s.many(inspector, "get_edited refresh get_selected_property")
    s(inspector, "inspect_resource", resource_path="res://mat.tres")
    if s.reference:
        s("node_property", "set", path="Title", property="text", value="Recorded")
    else:
        s(undo, "merge_mode", merge_mode="disable")
        s(undo, "create_action", name="Record title")
        args = dict(path="Title", property="text")
        s(undo, "add_do_property", value="Recorded", **args)
        s(undo, "add_undo_property", value="", **args)
        s(undo, "add_do_method", path="Title", method="hide")
        s(undo, "add_undo_method", path="Title", method="show")
        s(undo, "commit_action")
    s(undo, "get_history")
    for action, expected in (("undo", ""), ("redo", "Recorded")):
        s(undo, action)
        value = s("node_property", "get", path="Title", property="text")
        s.check(value.get("value") == expected, f"{action} did not change label", (undo, action))
    s(undo, "clear")
    if not s.reference:
        s.check(s(undo, "get_history").get("history_count") == 0, "history not cleared", (undo, "clear"))
    s("scene_management", "save")
    s(fs, "select_file", path="res://logo.png")
    s.many(fs, "get_selected get_current_path")
    s(fs, "reimport", paths=["res://logo.png"])
    s(fs, "scan")
    time.sleep(0.5)
    for action in ("toast", "popup", "confirm"):
        title = "ActionTest " + action
        s("editor_notification", action, title=title, message="ActionTest notification")
        if action == "toast":
            s.check(wait_for(lambda: s.events().get("toast"), 0.6), "no visible toast")
        else:
            s.check(wait_for(lambda: title in s.events(), 0.8), "no visible dialog")
    s("editor_screenshot", "capture", view="window", max_width=480, save_path="res://screen.png")
    if not s.reference:
        s.check((s.project / "screen.png").exists(), "missing editor image")


def debug(s):
    s.many("debug_log", "print warning error rich", message="ActionTest log")
    s.many("debug_class_db", "get_class_list get_class_info get_class_methods get_class_properties get_class_signals get_inheriters class_exists", class_name="Node2D")
    s.many("debug_performance", "get_fps get_memory get_monitors get_render_info")


def scenes(s):
    m, run = "scene_management", "scene_run"
    s.new("Scenes", "Node2D")
    s.node("Label", "Label")
    s("node_property", "set", path="Label", property="text", value="Scene")
    s(m, "save")
    s("scene_capture", "capture", root_path=".", mode="json")
    path = "res://Scenes.tscn"
    for mode in ("image_inproc", "image"):
        shot = s("scene_capture", "capture", scenePath=path, mode=mode, width=240, height=160,
                 background=[0.2, 0.3, 0.5, 1])
        s.check(base64.b64decode(shot.get("pngBase64", "")).startswith(b"\x89PNG"), mode + " empty")
    s(m, "save_as", path="res://Saved.tscn")
    s.check((s.project / "Saved.tscn").exists(), "save_as did not write scene")
    s(m, "reload")
    time.sleep(0.5)
    s(m, "close")
    time.sleep(0.4)
    s.check(s(m, "get_current").get("path") != "res://Saved.tscn", "scene not closed", (m, "close"))
    s.open("res://game.tscn")
    for action in ("play_main", "play_current", "play_custom"):
        s(run, action, **({"path": "res://unit.tscn"} if action == "play_custom" else {}))
        s.check(wait_for(lambda: s.events().get("playing")), "no running scene")
        time.sleep(1.2)
        if action == "play_main":
            s("debug_profiler", "start")
            s.check(s("debug_profiler", "is_active").get("active"), "profiler did not start")
            s("debug_profiler", "stop")
            s.check(s("debug_profiler", "is_active").get("active") is False, "profiler did not stop")
        if action in ("play_current", "play_custom"):
            pid = s.project / ".launch"
            before = pid.read_text() if pid.exists() else None
            scene = s.events().get("running")
            result = s(run, "restart")
            s.check(result.get("scene") == scene, "incorrect restart scene")
            if action == "play_current":
                s.check(wait_for(lambda: pid.exists() and pid.read_text() not in ("", before)), "game process not replaced")
            else:
                time.sleep(1.0)
            s.check(s.events().get("playing") and s.events().get("running") == scene, "restart changed scene")
        s(run, "stop")
        s.check(wait_for(lambda: not s.events().get("playing")), "game not stopped")
        time.sleep(0.4)


def runtime(s):
    g, i, c, k = "game_run", "runtime_inspect", "runtime_control", "runtime_input"
    s(g, "play", scene="res://game.tscn", bridge=True)
    try:
        if s.reference:
            time.sleep(1.5)
            s(g, "status")
        else:
            s.check(wait_for(lambda: s(g, "status").get("bridge_connected"), 6), "bridge unavailable")
        s(i, "get_scene_tree")
        s(i, "get_node_info", path="Title")
        s(i, "find_nodes", type="Label")
        s(i, "get_performance")
        s(c, "set_property", path="Title", property="text", value="Test")
        s.check(s(i, "get_property", path="Title", property="text").get("value") == "Test", "runtime property lost")
        def state(key):
            return s(i, "get_property", path="Game", property=key).get("value")
        s(c, "call_method", path="Title", method="hide")
        s.check(s(i, "get_property", path="Title", property="visible").get("value") is False,
                "runtime method not invoked", (c, "call_method"))
        s(c, "call_method", path="Title", method="show")
        before = state("signal_count")
        s(c, "emit_signal", path="Title", signal="renamed", args=[])
        s.check(s(c, "eval", expression="7 * 8").get("value") == 56, "expression result")
        s.check(state("signal_count") == before + 1, "runtime signal not received", (c, "emit_signal"))
        for cmd, paused in (("pause", True), ("resume", False)):
            s.check(s(c, cmd).get("paused") is paused, "wrong pause state")
        for cmd, pressed in (("action_press", True), ("action_release", False)):
            s(k, cmd, action_name="ui_accept")
            value = s(c, "call_method", path="Game", method="accepted")
            s.check(value.get("return") is pressed, "InputMap state did not change", (k, cmd))
        for pressed in (True, False):
            s(k, "key", keycode=65, pressed=pressed)
        positions = [12] if s.reference else [22, 20, 18, 16, 14, 12]
        for x in positions:
            s(k, "mouse_move", x=x, y=15)
        motions = state("motions")
        s.check(all(str(x) in motions for x in positions), f"missing mouse movement in {motions}", (k, "mouse_move"))
        s(k, "mouse_click", x=12, y=15, button=1)
        s(k, "type_text", text="Godot")
        time.sleep(0.2)
        for key, cmd, expected in (("key_down", "key", True), ("key_up", "key", True),
                                   ("clicked", "mouse_click", True),
                                   ("typed", "type_text", "Godot")):
            s.check(state(key) == expected, f"game did not receive {key}", (k, cmd))
        s.reject(k, "action_press", action_name="missing_action")
        s.reject(i, "get_property", path="Title", property="missing_property")
        s.reject(c, "set_property", path="Title", property="missing_property", value=1)
        s.reject(c, "call_method", path="Title", method="missing_method")
        s.reject(c, "emit_signal", path="Title", signal="missing_signal")
        shot = s("runtime_capture", "screenshot", max_size=256)
        s.check(base64.b64decode(shot.get("png_base64", "")).startswith(b"\x89PNG"), "empty runtime screenshot")
        s(g, "get_output", max_lines=10)
        s.check(s(g, "get_errors").get("error_count") == 0, "game reported errors")
        s(c, "quit")
        s.check(wait_for(lambda: not s(g, "status").get("running"), 5), "quit failed")
        s(g, "play", scene="res://unit.tscn")
    finally:
        s(g, "stop")
    s.check(wait_for(lambda: not s(g, "status").get("running")), "stop failed")


SUITES = {f.__name__: f for f in (
    files, project, resources, scripts, nodes, content, art, maps, audio, animation,
    geometry, physics, surfaces, lighting, ui, editor, debug, scenes, runtime,
)}
