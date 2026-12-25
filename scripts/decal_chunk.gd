extends Node2D
## One square of the ground details (grass, flowers, pebbles ...): a batch of
## cells from the decal atlas, drawn once. Items are (x, y, cell id) triples.
##
## Grass and flowers bend away from the boots (shaders/grass_sway.gdshader), so
## every vertex carries its height up the blade and a phase: quiet things such as
## pebbles get a height of zero and stay where they are.

const GrassShader := preload("res://shaders/grass_sway.gdshader")

var atlas: Texture2D
var items := PackedInt32Array()
var parts: Array[Rect2] = []  # for each cell id, the painted part of the cell
var cell := 96.0
var cols := 8
var anchor := Vector2.ZERO    # anchor of a cell, in atlas pixels
var pixel := 0.4              # world pixels per atlas pixel
var swaying := {}             # cell id -> true if it is a blade of grass, not a stone
var centre := Vector2.ZERO    # where the square sits in the world


func _ready() -> void:
	var sway := ShaderMaterial.new()
	sway.shader = GrassShader
	material = sway


func _draw() -> void:
	var offset := anchor * pixel
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in range(0, items.size(), 3):
		var id := items[i + 2]
		var part := parts[id]
		@warning_ignore("integer_division")
		var corner := Vector2(id % cols, id / cols) * cell
		var x := float(items[i])
		var y := float(items[i + 1])
		for f: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			points.append(Vector2(x, y) - offset + (part.position + part.size * f) * pixel)
			uvs.append(corner + part.position + part.size * f)
			# how far up the blade the vertex is, and a phase of its own
			var tip := 0.0
			if swaying.get(id, false):
				tip = 1.0 - f.y          # the top of the cell is the tip of the blade
			colors.append(Color(tip, fposmod(x * 0.37 + y * 0.71, 1.0), 0.0, 1.0))
		var at := points.size() - 4
		indices.append_array([at, at + 1, at + 2, at, at + 2, at + 3])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors, uvs,
			PackedInt32Array(), PackedFloat32Array(), atlas.get_rid())


## Which cells bend: grass, flowers, ferns — the ones standing up off the ground.
func mark_swaying(ids: Array) -> void:
	for id: Variant in ids:
		swaying[int(id)] = true


## Most of a cell is empty, and empty pixels still cost the video card time:
## this finds the painted rectangle of every cell of an atlas.
static func painted_parts(image: Image, side: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	@warning_ignore("integer_division")
	for y in image.get_height() / side:
		@warning_ignore("integer_division")
		for x in image.get_width() / side:
			var used := image.get_region(Rect2i(x * side, y * side, side, side)).get_used_rect()
			out.append(Rect2(used.grow(2).intersection(Rect2i(0, 0, side, side))))
	return out
