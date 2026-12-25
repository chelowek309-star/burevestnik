extends Node2D
## The blades the player is wading through: the tufts standing in front of his
## boots are drawn once more, after the people, so he sinks into the grass up to
## the waist instead of walking over a painted mat.

const TuftChunk := preload("res://scripts/tuft_chunk.gd")

var chunks: Array = []         # nodes of scripts/tuft_chunk.gd
var player: Node2D = null
var reach := 240.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	var foot: Vector2 = player.position
	var front: float = foot.y - 3.0
	var ci := get_canvas_item()
	var keep := PackedInt32Array()
	for chunk: Node2D in chunks:
		if chunk.centre.distance_squared_to(foot) > reach * reach:
			continue
		var items: PackedInt32Array = chunk.items
		keep.clear()
		for i in range(0, items.size(), 5):
			if float(items[i + 1]) > front:
				keep.append_array([items[i], items[i + 1], items[i + 2], items[i + 3], items[i + 4]])
		if not keep.is_empty():
			TuftChunk.emit(ci, chunk, keep, chunk.position)
