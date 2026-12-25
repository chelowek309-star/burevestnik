extends Node2D
## A square of standing vegetation: quads anchored at the root, so the blades
## rise off the ground instead of lying on it. The vertices carry their height up
## the blade, a phase and the root; shaders/tufts.gdshader adds wind, the boots
## and the trodden places.
##
## Items are (x, y, cell id, scale, phase) with the scale in 1/64ths.

var atlas: Texture2D
var items := PackedInt32Array()
var parts: Array = []          # per cell: Vector4(x0, y0, x1, y1) inside the cell, atlas pixels
var cell := Vector2(96.0, 144.0)
var cols := 8
var anchor := Vector2(48.0, 130.0)
var pixel := 0.3846            # world pixels per atlas pixel
var centre := Vector2.ZERO


## Writes the quads of `items` into `ci`. `origin` is where the node sits in the
## world: the quads are placed relative to it. Shared with tuft_front.gd.
static func emit(ci: RID, chunk: Node2D, items: PackedInt32Array, origin: Vector2) -> void:
	if items.is_empty() or chunk.atlas == null:
		return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var cols := int(chunk.cols)
	var anchor: Vector2 = chunk.anchor
	var cell: Vector2 = chunk.cell
	var parts: Array = chunk.parts
	var pixel: float = chunk.pixel
	for i in range(0, items.size(), 5):
		var id := items[i + 2]
		if id < 0 or id >= parts.size():
			continue
		var part: Vector4 = parts[id]
		var s := float(items[i + 3]) / 64.0
		var px := pixel * s
		var base := Vector2(float(items[i]), float(items[i + 1])) - origin
		var left := base.x + (part.x - anchor.x) * px
		var right := base.x + (part.z - anchor.x) * px
		var top := base.y + (part.y - anchor.y) * px
		var bottom := base.y + (part.w - anchor.y) * px
		var reach := maxf(1.0, bottom - top)
		@warning_ignore("integer_division")
		var corner := Vector2(float(id % cols), float(id / cols)) * cell
		var phase := float(items[i + 4]) / 255.0
		var at := points.size()
		for f: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var vy := lerpf(top, bottom, f.y)
			var vx := lerpf(left, right, f.x)
			points.append(Vector2(vx, vy))
			uvs.append((corner + Vector2(lerpf(part.x, part.z, f.x), lerpf(part.y, part.w, f.y)))
					/ chunk.atlas.get_size())
			colors.append(Color(clampf((base.y - vy) / reach, 0.0, 1.0), phase, base.y, 1.0))
		indices.append_array([at, at + 1, at + 2, at, at + 2, at + 3])
	RenderingServer.canvas_item_add_triangle_array(ci, indices, points, colors, uvs,
			PackedInt32Array(), PackedFloat32Array(), atlas_rid(chunk))


static func atlas_rid(chunk: Node2D) -> RID:
	return chunk.atlas.get_rid()


func _draw() -> void:
	emit(get_canvas_item(), self, items, position)
