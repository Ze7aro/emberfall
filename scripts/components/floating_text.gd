extends Node2D
class_name EmberfallFloatingText

## A few lines of text that pop up over a node (the hero), follow it while
## rising and fade out: what a chest just gave. Lines come in one after
## another so each can be read.

const LIFETIME := 2.4
const FADE_TIME := 0.5
const LINE_DELAY := 0.18
const LINE_HEIGHT := 20.0
const RISE := 26.0
const WIDTH := 300.0

## [{"text": String, "color": Color}], already translated.
var lines: Array = []
var target: Node2D
var _age := 0.0
var _font: Font

func _ready() -> void:
	z_index = 50
	_font = load("res://scripts/ui/UiTheme.gd").bold_font()
	_follow()

func _process(delta: float) -> void:
	if GameState.screen != "playing":
		return
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	_follow()
	queue_redraw()

func _follow() -> void:
	if is_instance_valid(target):
		position = target.position + Vector2(0, -52.0 - RISE * _age / LIFETIME)

func _draw() -> void:
	var fade := clampf((LIFETIME - _age) / FADE_TIME, 0.0, 1.0)
	for i in lines.size():
		var since := _age - LINE_DELAY * i
		if since < 0.0:
			continue
		var alpha := fade * clampf(since / 0.12, 0.0, 1.0)
		# The first line goes on top; the last one sits right over the hero.
		var at := Vector2(-WIDTH / 2.0, -LINE_HEIGHT * (lines.size() - 1 - i))
		var font_size := 18 if since < 0.12 else 16
		var text := str(lines[i]["text"])
		draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size, 6, Color(0.04, 0.02, 0.08, alpha))
		draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size, Color(lines[i]["color"], alpha))
