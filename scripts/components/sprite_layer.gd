extends Node2D

## Normal-blend child used by effects whose own node draws additively: the
## sprite art keeps its dark outline and colors instead of washing out, while
## the parent keeps its additive glow, trails and sparks. The parent passes a
## painter that receives this node as the canvas and redraws it when needed.
## Created through EmberfallVfxArt.sprite_layer().

var painter: Callable
var filter := CanvasItem.TEXTURE_FILTER_NEAREST

func _ready() -> void:
	texture_filter = filter

func _draw() -> void:
	if painter.is_valid():
		painter.call(self)
