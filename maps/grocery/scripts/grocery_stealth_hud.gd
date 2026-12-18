class_name GroceryStealthHud
extends StealthHud

## The shared stealth HUD with this map's card in the bottom left corner: how the player stands,
## how loud they are (rising bars, green to red) and their stamina, in the shopping list's style.

const CARD := Vector2(204, 96)
const BARS := 14
## PlayerController.get_noise_level() -> [share of the bars lit, text, colour].
const LEVELS := {
	"SILENT": [0.0, "Silent", Color(0.43, 0.45, 0.46)],
	"QUIET": [0.28, "Quiet", Color(0.12, 0.45, 0.29)],
	"NORMAL": [0.6, "Audible", Color(0.8, 0.5, 0.03)],
	"LOUD": [1.0, "Loud!", Color(0.78, 0.17, 0.14)],
}

var _card: Control
var _level := 0.0


func _ready() -> void:
	super()
	_stance.visible = false
	_stamina_bar.modulate.a = 0.0   # drawn on the card instead
	_card = Control.new()
	_card.name = "NoiseCard"
	_card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_card.position = Vector2(18, -CARD.y - 18)
	_card.size = CARD
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_draw_card)
	add_child(_card)
	# The captions stay above the card.
	captions.offset_top -= 24.0
	captions.offset_bottom -= 24.0


func _process(delta: float) -> void:
	super(delta)
	_stamina_bar.visible = false
	var director := StealthDirector.find(self)
	_card.visible = director == null or director.status < StealthDirector.Status.CAUGHT
	var target: float = LEVELS[_noise_level()][0]
	_level = move_toward(_level, target, delta * (4.0 if target > _level else 2.0))
	_card.queue_redraw()


func _noise_level() -> String:
	var player := get_tree().get_first_node_in_group("player")
	return player.get_noise_level() if player and player.has_method("get_noise_level") else "SILENT"


func _draw_card() -> void:
	var font := _banner.get_theme_default_font()
	var player := get_tree().get_first_node_in_group("player")
	var crouched: bool = player != null and player.get("is_crouching") == true
	var level: Array = LEVELS[_noise_level()]
	_card.draw_rect(Rect2(Vector2(3, 4), CARD), Color(0, 0, 0, 0.28))
	_card.draw_rect(Rect2(Vector2.ZERO, CARD), GroceryListPanel.PAPER)
	_card.draw_rect(Rect2(0, 0, 46, CARD.y), GroceryListPanel.GREEN)
	_figure(Vector2(23, 60), crouched)
	_card.draw_string(font, Vector2(0, 82), "CROUCH" if crouched else "STAND", HORIZONTAL_ALIGNMENT_CENTER, 46, 10, Color.WHITE)
	# Noise.
	_card.draw_string(font, Vector2(56, 19), "NOISE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GroceryListPanel.SOFT)
	_card.draw_string(font, Vector2(56, 20), level[1], HORIZONTAL_ALIGNMENT_RIGHT, CARD.x - 66, 14, level[2])
	var room := CARD.x - 66.0
	var step := room / BARS
	var time := Time.get_ticks_msec() / 1000.0
	for i in BARS:
		var share := (i + 0.5) / BARS
		var lit := share < _level
		var height := lerpf(7.0, 28.0, share)
		if lit:   # the lit bars dance a little
			height += sin(time * 13.0 + i * 1.7) * 2.0
		var colour := Color(GroceryListPanel.INK, 0.14)
		if lit:
			colour = GroceryListPanel.GREEN if share < 0.36 else (Color(0.9, 0.62, 0.08) if share < 0.68 else GroceryListPanel.RED)
		_card.draw_rect(Rect2(56 + i * step, 56 - height, step - 3.0, height), colour)
	# Stamina.
	var stamina := get_stamina()
	if stamina == null:
		return
	var low := not stamina.can_start_sprint()
	var text := "STAMINA"
	if stamina.is_exhausted():
		text = "OUT OF BREATH · release Shift"
	elif low:
		text = "CATCH YOUR BREATH"
	_card.draw_string(font, Vector2(56, 73), text, HORIZONTAL_ALIGNMENT_LEFT, room, 9 if stamina.is_exhausted() else 11, GroceryListPanel.RED if low else GroceryListPanel.SOFT)
	var bar := Rect2(56, 79, room, 7)
	_card.draw_rect(bar, Color(GroceryListPanel.INK, 0.14))
	_card.draw_rect(Rect2(bar.position, Vector2(bar.size.x * stamina.get_ratio(), bar.size.y)), GroceryListPanel.RED if low else Color(0.16, 0.5, 0.72))
	var mark := bar.position.x + bar.size.x * stamina.min_to_start / stamina.max_stamina
	_card.draw_line(Vector2(mark, bar.position.y - 2), Vector2(mark, bar.end.y + 2), GroceryListPanel.INK, 1.5)


## A little figure standing on `foot`, upright or crouching.
func _figure(foot: Vector2, crouched: bool) -> void:
	var white := Color.WHITE
	if crouched:
		_card.draw_circle(foot + Vector2(6, -25), 5.0, white)
		_card.draw_polyline(PackedVector2Array([foot + Vector2(3, -19), foot + Vector2(-7, -9), foot + Vector2(5, -8), foot + Vector2(-1, 0), foot + Vector2(6, 0)]), white, 4.5, true)
		_card.draw_line(foot + Vector2(1, -16), foot + Vector2(10, -11), white, 3.0, true)
	else:
		_card.draw_circle(foot + Vector2(0, -38), 5.5, white)
		_card.draw_line(foot + Vector2(0, -31), foot + Vector2(0, -15), white, 8.0, true)
		for s in [-1.0, 1.0]:
			_card.draw_line(foot + Vector2(s * 2.0, -16), foot + Vector2(s * 4.0, 0), white, 3.8, true)
			_card.draw_line(foot + Vector2(s * 4.0, -29), foot + Vector2(s * 8.0, -15), white, 3.0, true)
