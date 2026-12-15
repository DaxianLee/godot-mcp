@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"

## TileMap tools for Godot MCP
## Provides TileSet management and TileMap cell operations


func get_tools() -> Array[Dictionary]:
	var pair := {"type": "array", "items": {"type": "integer"}, "minItems": 2, "maxItems": 2}
	var rect := {"type": "array", "items": {"type": "integer"}, "minItems": 4, "maxItems": 4}
	return [
		_definition("cells", "Edit TileMapLayer or legacy TileMap cells. Use node_path, [x,y] coordinates and a [x,y,width,height] rectangle.",
			["set_cell", "set_cells", "get_cell", "erase", "clear", "fill_rect", "get_used", "get_info", "get_used_rect"],
			{"node_path": "string", "coords": pair, "source_id": "integer", "atlas_coords": pair,
			"alternative": "integer", "cells": {"type": "array", "items": {"type": "object"}}, "rect": rect, "layer": "integer"}),
		_definition("tileset", "Inspect TileSet resources or manage a TileMapLayer atlas and its tiles.",
			["info", "create_atlas", "add_tile", "list_tiles", "list_sources", "get_source", "get_tile_data"],
			{"node_path": "string", "tileset_path": "string", "source_id": "integer", "texture_path": "string",
			"region_size": pair, "size": pair, "atlas_coords": pair, "alternative_id": "integer", "auto_tiles": "boolean"})
	]


func execute(tool_name: String, args: Dictionary) -> Dictionary:
	var node := _find_node_by_path(args.get("node_path", "")) if args.has("node_path") else null
	if tool_name == "cells":
		if node is TileMap: return _execute_tilemap(args)
		if not node is TileMapLayer: return _error("Expected a TileMapLayer or TileMap")
		return _layer_cells(args)
	if node is TileMapLayer and args.get("action") in ["info", "create_atlas", "add_tile", "list_tiles"]:
		return _layer_tileset(args)
	match args.get("action"):
		"info": return _get_tileset_info(args)
		"list_sources": return _list_tileset_sources(args)
		"get_source": return _get_tileset_source(args)
		"list_tiles": return _list_tiles(args)
		"get_tile_data": return _get_tile_data(args)
	return _error("A TileMapLayer is required to edit an atlas")


func _get_tileset(args: Dictionary) -> TileSet:
	# Try to get TileSet from TileMap node
	var path = args.get("node_path", "")
	if not path.is_empty():
		var node = _find_node_by_path(path)
		if node is TileMap or node is TileMapLayer:
			return node.tile_set

	# Try to load TileSet from resource path
	var tileset_path = args.get("tileset_path", "")
	if not tileset_path.is_empty():
		if not tileset_path.begins_with("res://"):
			tileset_path = "res://" + tileset_path
		if ResourceLoader.exists(tileset_path):
			return load(tileset_path) as TileSet

	return null


func _get_tileset_info(args: Dictionary) -> Dictionary:
	var tileset = _get_tileset(args)
	if not tileset:
		return _error("TileSet not found. Provide 'path' (TileMap node) or 'tileset_path' (resource)")

	var info = {
		"tile_size": _serialize_value(tileset.tile_size),
		"source_count": tileset.get_source_count(),
		"physics_layers_count": tileset.get_physics_layers_count(),
		"terrain_sets_count": tileset.get_terrain_sets_count(),
		"navigation_layers_count": tileset.get_navigation_layers_count(),
		"custom_data_layers_count": tileset.get_custom_data_layers_count()
	}

	# List custom data layer names
	var custom_layers: Array[String] = []
	for i in range(tileset.get_custom_data_layers_count()):
		custom_layers.append(tileset.get_custom_data_layer_name(i))
	info["custom_data_layers"] = custom_layers

	return _success(info)


func _list_tileset_sources(args: Dictionary) -> Dictionary:
	var tileset = _get_tileset(args)
	if not tileset:
		return _error("TileSet not found")

	var sources: Array[Dictionary] = []
	for i in range(tileset.get_source_count()):
		var source_id = tileset.get_source_id(i)
		var source = tileset.get_source(source_id)
		var source_info = {
			"id": source_id,
			"type": str(source.get_class())
		}

		if source is TileSetAtlasSource:
			source_info["texture"] = str(source.texture.resource_path) if source.texture else null
			source_info["texture_region_size"] = _serialize_value(source.texture_region_size)
			source_info["tile_count"] = source.get_tiles_count()
		elif source is TileSetScenesCollectionSource:
			source_info["scene_count"] = source.get_scene_tiles_count()

		sources.append(source_info)

	return _success({
		"count": sources.size(),
		"sources": sources
	})


func _get_tileset_source(args: Dictionary) -> Dictionary:
	var tileset = _get_tileset(args)
	if not tileset:
		return _error("TileSet not found")

	var source_id = args.get("source_id", 0)
	if not tileset.has_source(source_id):
		return _error("Source not found: %d" % source_id)

	var source = tileset.get_source(source_id)
	var info = {
		"id": source_id,
		"type": str(source.get_class())
	}

	if source is TileSetAtlasSource:
		info["texture"] = str(source.texture.resource_path) if source.texture else null
		info["texture_region_size"] = _serialize_value(source.texture_region_size)
		info["separation"] = _serialize_value(source.separation)
		info["margins"] = _serialize_value(source.margins)
		info["tile_count"] = source.get_tiles_count()

		# List all atlas coordinates
		var tiles: Array[Dictionary] = []
		for j in range(source.get_tiles_count()):
			var coords = source.get_tile_id(j)
			tiles.append({
				"atlas_coords": _serialize_value(coords),
				"size_in_atlas": _serialize_value(source.get_tile_size_in_atlas(coords)),
				"alternative_count": source.get_alternative_tiles_count(coords)
			})
		info["tiles"] = tiles

	elif source is TileSetScenesCollectionSource:
		var scenes: Array[Dictionary] = []
		for j in range(source.get_scene_tiles_count()):
			var scene_id = source.get_scene_tile_id(j)
			var scene = source.get_scene_tile_scene(scene_id)
			scenes.append({
				"id": scene_id,
				"scene": str(scene.resource_path) if scene else null
			})
		info["scenes"] = scenes

	return _success(info)


func _list_tiles(args: Dictionary) -> Dictionary:
	var tileset = _get_tileset(args)
	if not tileset:
		return _error("TileSet not found")

	var source_id = args.get("source_id", 0)
	if not tileset.has_source(source_id):
		return _error("Source not found: %d" % source_id)

	var source = tileset.get_source(source_id)
	var tiles: Array[Dictionary] = []

	if source is TileSetAtlasSource:
		for i in range(source.get_tiles_count()):
			var coords = source.get_tile_id(i)
			var tile_info = {
				"atlas_coords": _serialize_value(coords),
				"size_in_atlas": _serialize_value(source.get_tile_size_in_atlas(coords))
			}

			# Get alternative tiles
			var alternatives: Array[int] = []
			for alt_idx in range(source.get_alternative_tiles_count(coords)):
				alternatives.append(source.get_alternative_tile_id(coords, alt_idx))
			tile_info["alternatives"] = alternatives

			tiles.append(tile_info)
	elif source is TileSetScenesCollectionSource:
		for i in range(source.get_scene_tiles_count()):
			var scene_id = source.get_scene_tile_id(i)
			var scene = source.get_scene_tile_scene(scene_id)
			tiles.append({
				"scene_id": scene_id,
				"scene_path": str(scene.resource_path) if scene else null
			})

	return _success({
		"source_id": source_id,
		"count": tiles.size(),
		"tiles": tiles
	})


func _get_tile_data(args: Dictionary) -> Dictionary:
	var tileset = _get_tileset(args)
	if not tileset:
		return _error("TileSet not found")

	var source_id = args.get("source_id", 0)
	if not tileset.has_source(source_id):
		return _error("Source not found: %d" % source_id)

	var source = tileset.get_source(source_id)
	if not source is TileSetAtlasSource:
		return _error("Source is not an atlas source")

	var atlas_coords := _xy(args.get("atlas_coords"))
	var alternative_id = args.get("alternative_id", 0)

	if not source.has_tile(atlas_coords):
		return _error("Tile not found at coords: %s" % str(atlas_coords))

	var tile_data = source.get_tile_data(atlas_coords, alternative_id)
	if not tile_data:
		return _error("Tile data not found")

	var info = {
		"atlas_coords": _serialize_value(atlas_coords),
		"alternative_id": alternative_id,
		"texture_origin": _serialize_value(tile_data.texture_origin),
		"modulate": _serialize_value(tile_data.modulate),
		"z_index": tile_data.z_index,
		"y_sort_origin": tile_data.y_sort_origin,
		"probability": tile_data.probability
	}

	# Get custom data
	var custom_data = {}
	for i in range(tileset.get_custom_data_layers_count()):
		var layer_name = tileset.get_custom_data_layer_name(i)
		custom_data[layer_name] = tile_data.get_custom_data(layer_name)
	info["custom_data"] = custom_data

	return _success(info)


# ==================== TILEMAP ====================

func _execute_tilemap(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")
	var path = args.get("node_path", "")

	if path.is_empty():
		return _error("Path is required")

	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)
	if not node is TileMap:
		return _error("Node is not a TileMap: %s" % path)

	var tilemap = node as TileMap

	match action:
		"get_info":
			return _get_tilemap_info(tilemap)
		"get_cell":
			return _get_tilemap_cell(tilemap, args)
		"set_cells":
			if not args.get("cells") is Array: return _error("Expected an array of cells")
			var count := 0
			for spec in args.cells:
				if not spec is Dictionary or not spec.has("coords"): continue
				var result := _set_tilemap_cell(tilemap, spec.merged({"layer": args.get("layer", 0)}, true))
				if not result.success: return result
				count += 1
			return _success({"written": count, "requested": args.cells.size()})
		"set_cell":
			return _set_tilemap_cell(tilemap, args)
		"erase":
			return _erase_tilemap_cell(tilemap, args)
		"fill_rect":
			return _fill_tilemap_rect(tilemap, args)
		"clear":
			return _clear_tilemap_layer(tilemap, args)
		"get_used":
			return _get_used_cells(tilemap, args)
		"get_used_rect":
			return _get_used_rect(tilemap, args)
		_:
			return _error("Unknown action: %s" % action)


func _get_tilemap_info(tilemap: TileMap) -> Dictionary:
	var info = {
		"path": _get_scene_path(tilemap),
		"layers_count": tilemap.get_layers_count(),
		"has_tileset": tilemap.tile_set != null
	}

	if tilemap.tile_set:
		info["tile_size"] = _serialize_value(tilemap.tile_set.tile_size)

	# Layer info
	var layers: Array[Dictionary] = []
	for i in range(tilemap.get_layers_count()):
		layers.append({
			"index": i,
			"name": tilemap.get_layer_name(i),
			"enabled": tilemap.is_layer_enabled(i),
			"modulate": _serialize_value(tilemap.get_layer_modulate(i)),
			"y_sort_enabled": tilemap.is_layer_y_sort_enabled(i),
			"z_index": tilemap.get_layer_z_index(i)
		})
	info["layers"] = layers

	return _success(info)


func _get_tilemap_cell(tilemap: TileMap, args: Dictionary) -> Dictionary:
	var layer = args.get("layer", 0)
	var coords := _xy(args.get("coords"))

	if layer < 0 or layer >= tilemap.get_layers_count():
		return _error("Invalid layer: %d" % layer)

	var source_id = tilemap.get_cell_source_id(layer, coords)
	var atlas_coords = tilemap.get_cell_atlas_coords(layer, coords)
	var alternative_id = tilemap.get_cell_alternative_tile(layer, coords)

	if source_id == -1:
		return _success({
			"coords": _serialize_value(coords),
			"layer": layer,
			"empty": true
		})

	return _success({
		"coords": _serialize_value(coords),
		"layer": layer,
		"source_id": source_id,
		"atlas_coords": _serialize_value(atlas_coords),
		"alternative_id": alternative_id,
		"empty": false
	})


func _set_tilemap_cell(tilemap: TileMap, args: Dictionary) -> Dictionary:
	var layer = args.get("layer", 0)
	var coords := _xy(args.get("coords"))
	var source_id = args.get("source_id", 0)
	var atlas_coords := _xy(args.get("atlas_coords"))
	var alternative_id = args.get("alternative", 0)

	if layer < 0 or layer >= tilemap.get_layers_count():
		return _error("Invalid layer: %d" % layer)

	tilemap.set_cell(layer, coords, source_id, atlas_coords, alternative_id)

	return _success({
		"coords": _serialize_value(coords),
		"layer": layer,
		"source_id": source_id,
		"atlas_coords": _serialize_value(atlas_coords),
		"alternative_id": alternative_id
	}, "Cell set")


func _erase_tilemap_cell(tilemap: TileMap, args: Dictionary) -> Dictionary:
	var layer = args.get("layer", 0)
	var coords := _xy(args.get("coords"))

	if layer < 0 or layer >= tilemap.get_layers_count():
		return _error("Invalid layer: %d" % layer)

	tilemap.erase_cell(layer, coords)

	return _success({
		"coords": _serialize_value(coords),
		"layer": layer
	}, "Cell erased")


func _fill_tilemap_rect(tilemap: TileMap, args: Dictionary) -> Dictionary:
	var layer = args.get("layer", 0)
	var rect_dict = args.get("rect")
	if rect_dict is Array and rect_dict.size() == 4:
		rect_dict = {"x": rect_dict[0], "y": rect_dict[1], "width": rect_dict[2], "height": rect_dict[3]}
	if not rect_dict is Dictionary: return _error("Expected rect=[x,y,w,h]")
	var source_id = args.get("source_id", 0)
	var atlas_coords := _xy(args.get("atlas_coords"))
	var alternative_id = args.get("alternative", 0)

	if layer < 0 or layer >= tilemap.get_layers_count():
		return _error("Invalid layer: %d" % layer)

	var start_x = int(rect_dict.get("x", 0))
	var start_y = int(rect_dict.get("y", 0))
	var width = int(rect_dict.get("width", 1))
	var height = int(rect_dict.get("height", 1))

	if width <= 0 or height <= 0 or width * height > 1000000: return _error("Invalid rectangle size")
	var cells_set = 0
	for x in range(start_x, start_x + width):
		for y in range(start_y, start_y + height):
			tilemap.set_cell(layer, Vector2i(x, y), source_id, atlas_coords, alternative_id)
			cells_set += 1

	return _success({
		"layer": layer,
		"rect": rect_dict,
		"cells_set": cells_set,
		"source_id": source_id,
		"atlas_coords": _serialize_value(atlas_coords)
	}, "Rectangle filled with %d cells" % cells_set)


func _clear_tilemap_layer(tilemap: TileMap, args: Dictionary) -> Dictionary:
	var layer = args.get("layer", 0)

	if layer < 0 or layer >= tilemap.get_layers_count():
		return _error("Invalid layer: %d" % layer)

	tilemap.clear_layer(layer)

	return _success({
		"layer": layer
	}, "Layer %d cleared" % layer)


func _get_used_cells(tilemap: TileMap, args: Dictionary) -> Dictionary:
	var layer = args.get("layer", 0)

	if layer < 0 or layer >= tilemap.get_layers_count():
		return _error("Invalid layer: %d" % layer)

	var cells = tilemap.get_used_cells(layer)
	var cells_array: Array[Dictionary] = []

	# Limit to first 1000 cells to prevent huge responses
	var limit = mini(cells.size(), 1000)
	for i in range(limit):
		cells_array.append(_serialize_value(cells[i]))

	return _success({
		"layer": layer,
		"total_count": cells.size(),
		"returned_count": cells_array.size(),
		"cells": cells_array,
		"truncated": cells.size() > 1000
	})


func _get_used_rect(tilemap: TileMap, args: Dictionary) -> Dictionary:
	var rect = tilemap.get_used_rect()

	return _success({
		"rect": {
			"position": _serialize_value(rect.position),
			"size": _serialize_value(rect.size),
			"end": _serialize_value(rect.end)
		}
	})


func _xy(value, fallback := Vector2i.ZERO) -> Vector2i:
	if value is Array and value.size() >= 2: return Vector2i(value[0], value[1])
	if value is Dictionary: return Vector2i(value.get("x", 0), value.get("y", 0))
	return fallback


func _pair(v: Vector2i) -> Array:
	return [v.x, v.y]


func _paint(layer: TileMapLayer, coords: Vector2i, spec: Dictionary) -> void:
	layer.set_cell(coords, spec.get("source_id", 0), _xy(spec.get("atlas_coords")), spec.get("alternative", 0))


func _layer_cells(args: Dictionary) -> Dictionary:
	var layer := _find_node_by_path(args.get("node_path", "")) as TileMapLayer
	if not layer: return _error("Expected a TileMapLayer")
	var cell := _xy(args.get("coords"))
	match args.get("action"):
		"get_info":
			return _success({"name": layer.name, "enabled": layer.enabled, "has_tileset": layer.tile_set != null})
		"get_used_rect":
			var rect := layer.get_used_rect()
			return _success({"used_rect": _pair(rect.position) + _pair(rect.size)})
		"get_cell", "set_cell":
			if args.action == "set_cell": _paint(layer, cell, args)
			var id := layer.get_cell_source_id(cell)
			return _success({"coords": _pair(cell), "empty": id < 0, "source_id": id,
				"atlas_coords": _pair(layer.get_cell_atlas_coords(cell)), "alternative": layer.get_cell_alternative_tile(cell)})
		"erase":
			layer.erase_cell(cell)
			return _success({"coords": _pair(cell)})
		"clear":
			var n := layer.get_used_cells().size()
			layer.clear()
			return _success({"cleared": n})
		"get_used":
			var used := layer.get_used_cells()
			var r := layer.get_used_rect()
			return _success({"count": used.size(), "used_cells": used.map(_pair), "used_rect": _pair(r.position) + _pair(r.size)})
		"set_cells":
			if not args.get("cells") is Array: return _error("Expected an array of cells")
			var count := 0
			for spec in args.cells:
				if spec is Dictionary and spec.has("coords"):
					_paint(layer, _xy(spec.coords), spec)
					count += 1
			return _success({"written": count, "requested": args.cells.size()})
		"fill_rect":
			var r = args.get("rect")
			if not r is Array or r.size() != 4 or r[2] <= 0 or r[3] <= 0 or r[2]*r[3] > 1000000:
				return _error("Expected a positive rect=[x,y,w,h] up to one million cells")
			for x in range(int(r[2])):
				for y in range(int(r[3])):
					_paint(layer, Vector2i(r[0]+x, r[1]+y), args)
			return _success({"written": int(r[2])*int(r[3]), "rect": r})
	return _error("Unknown cell action")


func _layer_tileset(args: Dictionary) -> Dictionary:
	var layer := _find_node_by_path(args.node_path) as TileMapLayer
	if not layer: return _error("Expected a TileMapLayer")
	var tiles := layer.tile_set
	var id := int(args.get("source_id", 0))
	if args.action == "info":
		if not tiles: return _success({"has_tileset": false})
		var sources := []
		for i in tiles.get_source_count():
			var sid := tiles.get_source_id(i)
			var src := tiles.get_source(sid)
			sources.append({"id": sid, "type": src.get_class(), "tile_count": src.get_tiles_count()})
		return _success({"has_tileset": true, "tile_size": _pair(tiles.tile_size), "source_count": sources.size(), "sources": sources})
	if args.action == "create_atlas":
		var path := str(args.get("texture_path", ""))
		if not ResourceLoader.exists(path): return _error("Texture not found")
		var texture := load(path) as Texture2D
		var region := _xy(args.get("region_size"), Vector2i(16, 16))
		if not texture or region.x < 1 or region.y < 1: return _error("Invalid atlas or region_size")
		var created := tiles == null
		if created:
			tiles = TileSet.new()
			tiles.tile_size = region
			layer.tile_set = tiles
		var atlas := TileSetAtlasSource.new()
		atlas.texture = texture
		atlas.texture_region_size = region
		id = args.get("source_id", -1)
		if id >= 0 and tiles.has_source(id): return _error("Source ID in use")
		var grid := atlas.get_atlas_grid_size()
		if args.get("auto_tiles", true):
			if grid.x * grid.y > 100000: return _error("Too many tiles. Disable auto_tiles or increase region_size")
			for x in grid.x:
				for y in grid.y: atlas.create_tile(Vector2i(x, y))
		id = tiles.add_source(atlas, id)
		return _success({"source_id": id, "created_tileset": created, "texture": path, "region_size": _pair(region), "tiles_created": atlas.get_tiles_count()})
	if not tiles or not tiles.has_source(id): return _error("Missing tileset source")
	var atlas := tiles.get_source(id) as TileSetAtlasSource
	if not atlas: return _error("Expected atlas source")
	if args.action == "list_tiles":
		var coords := []
		for i in atlas.get_tiles_count(): coords.append(_pair(atlas.get_tile_id(i)))
		return _success({"source_id": id, "count": coords.size(), "tiles": coords})
	if args.action == "add_tile":
		var cell := _xy(args.get("atlas_coords"))
		var size := _xy(args.get("size"), Vector2i.ONE)
		if not atlas.has_room_for_tile(cell, size, 1, Vector2i.ZERO, 1): return _error("Tile overlaps or exceeds the atlas")
		atlas.create_tile(cell, size)
		return _success({"source_id": id, "atlas_coords": _pair(cell), "size": _pair(size)})
	return _error("Unknown atlas action")
