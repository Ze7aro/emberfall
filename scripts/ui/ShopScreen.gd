extends Control

const UiTheme := preload("res://scripts/ui/UiTheme.gd")
const DragScroll := preload("res://scripts/ui/DragScroll.gd")

## AUD-08: amount/cost/rarities now live only in GameState (COIN_OFFERS/
## ENERGY_OFFERS/CHEST_TIERS) — this screen just displays them and buys by
## index, instead of being the source of truth GameState blindly trusted.
const PANEL := UiTheme.BG_SLOT
const BORDER := UiTheme.BORDER_SOFT
const TURQ := UiTheme.ACCENT
const GOLD := Color("f4bd4e")
var content: VBoxContainer
## Dragging anywhere (buttons included) scrolls; only a short tap buys.
var _drag: DragScroll
## Longer than this (ms) under the finger is a hold, not a tap.
const TAP_MS := 350
const COLUMNS := 3

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.make_theme()
	Monetization.purchase_finished.connect(_on_store_finished)
	Monetization.rewarded_finished.connect(_on_store_finished)
	Monetization.prices_updated.connect(_rebuild)
	GameState.free_offers_changed.connect(_rebuild)
	GameState.energy_countdown_changed.connect(_refresh_ad_button.unbind(1)) # Every second.
	_rebuild()

## Builds the whole screen; called again after a purchase/ad so every button
## shows its current state. The scroll position is kept.
func _rebuild() -> void:
	var scroll_y := 0
	for child in get_children():
		if child is ScrollContainer:
			scroll_y = child.scroll_vertical
		remove_child(child)
		child.queue_free()
	var art := UiTheme.background("bg_tienda.png", 0.6)
	if art != null:
		add_child(art)
	var scroll := ScrollContainer.new(); scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); scroll.offset_top = UiTheme.CONTENT_TOP; scroll.offset_bottom = -120; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; add_child(scroll)
	_drag = DragScroll.new(scroll)
	_drag.tap_ms = TAP_MS
	scroll.add_child(_drag, false, Node.INTERNAL_MODE_BACK)
	var frame := MarginContainer.new(); frame.add_theme_constant_override("margin_left", 12); frame.add_theme_constant_override("margin_right", 12); frame.add_theme_constant_override("margin_top", 6); frame.add_theme_constant_override("margin_bottom", 18); frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL; scroll.add_child(frame)
	content = VBoxContainer.new(); content.custom_minimum_size = Vector2(0, 1520); content.size_flags_horizontal = Control.SIZE_EXPAND_FILL; content.add_theme_constant_override("separation", 10); frame.add_child(content)
	var header := HBoxContainer.new(); header.custom_minimum_size = Vector2(0, 72); content.add_child(header)
	var title := UiTheme.header("TIENDA", "La oscuridad también tiene sus recursos", 34); title.size_flags_horizontal = Control.SIZE_EXPAND_FILL; header.add_child(title)
	_add_section("GEMAS")
	_add_products(GameState.GEM_OFFERS, "GEMAS")
	_add_section("MONEDAS")
	_add_products(GameState.COIN_OFFERS, "MONEDAS")
	_add_section("ENERGÍA")
	_add_products(GameState.ENERGY_OFFERS, "ENERGÍA")
	_add_section("ESENCIA")
	_add_products(GameState.ESSENCE_OFFERS, "ESENCIA")
	_add_section("RUNA DE ACELERACIÓN")
	var hourglasses := HBoxContainer.new(); hourglasses.add_theme_constant_override("separation", 5); content.add_child(hourglasses)
	_ad_note = _free_note(); _ad_note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	hourglasses.add_child(_with_note(_hourglass_single_card(), _ad_note))
	for i in GameState.HOURGLASS_OFFERS.size(): hourglasses.add_child(_with_note(_product_card(GameState.HOURGLASS_OFFERS[i], "RUNA DE ACELERACIÓN", i), _free_note()))
	_add_section("BAÚLES")
	var chests := HBoxContainer.new(); chests.add_theme_constant_override("separation", 5); content.add_child(chests)
	for i in GameState.CHEST_TIERS.size(): chests.add_child(_chest_card(GameState.CHEST_TIERS[i], i))
	if scroll_y > 0:
		scroll.set_deferred("scroll_vertical", scroll_y)

## Rows of up to COLUMNS cards. "GRATIS" goes above its card, never inside,
## so every card is the same; the other cards of that row leave the same gap.
func _add_products(offers: Array, kind: String) -> void:
	for start in range(0, offers.size(), COLUMNS):
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 5); content.add_child(row)
		var last := mini(start + COLUMNS, offers.size())
		var any_free := range(start, last).any(func(i: int) -> bool: return _is_free(offers[i]))
		for i in range(start, start + COLUMNS):
			if i >= last:
				if start > 0: # Keeps the last row's cards as wide as the rest.
					var gap := Control.new(); gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(gap)
				continue
			var card := _product_card(offers[i], kind, i)
			if not any_free:
				row.add_child(card)
				continue
			var note := _free_note()
			note.text = "GRATIS" if _is_free(offers[i]) else ""
			row.add_child(_with_note(card, note))

## Costs nothing: the daily free ones and those paid by watching an ad.
func _is_free(offer: Dictionary) -> bool:
	return GameState.is_ad_offer_pending(str(offer.id)) if offer.has("usd") else int(offer.cost) == 0

func _free_note() -> Label:
	var note := Label.new(); note.name = "FreeNote"; note.custom_minimum_size = Vector2(0, 20); note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; note.clip_text = true
	note.add_theme_font_size_override("font_size", 13); note.add_theme_font_override("font", UiTheme.bold_font()); note.add_theme_color_override("font_color", UiTheme.ACCENT)
	return note

func _with_note(card: Control, note: Label) -> Control:
	var column := VBoxContainer.new(); column.size_flags_horizontal = Control.SIZE_EXPAND_FILL; column.add_theme_constant_override("separation", 1)
	column.add_child(note)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(card)
	return column

## Runs `action` on a short tap; a hold or a drag over the button only scrolls.
func _on_tap(button: Button, action: Callable) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.pressed.connect(func():
		if not _drag.blocks_tap():
			action.call())

## Result of a real-money purchase or a rewarded ad.
func _on_store_finished(_offer_id: String, success: bool, message: String) -> void:
	_rebuild()
	_show_toast(message, success)

const KIND_COLORS := {"GEMAS": UiTheme.PURPLE, "MONEDAS": GOLD, "ENERGÍA": TURQ, "ESENCIA": UiTheme.PURPLE, "RUNA DE ACELERACIÓN": GOLD}

func _add_section(text_value: String) -> void:
	var row := UiTheme.section_title(text_value, "", GOLD)
	row.custom_minimum_size = Vector2(0, 38)
	content.add_child(row)

const ART_DIR := "res://assets/ui/"
## Stable offer ids select art independently from catalogue order.
## Exact amounts and prices remain dynamic text from GameState.
const OFFER_ART := {
	"recarga_gemas_baja": "icons/gem.png",
	"recarga_gemas_media": "icons/gem.png",
	"bolsa_gemas_media": "icons/gem.png",
	"cofre_gemas_medio": "icons/gem.png",
	"cofre_gemas_grande": "icons/gem.png",
	"recarga_oro_gratis": "shop/gold_coins.png",
	"recarga_oro_baja": "shop/gold_stack.png",
	"recarga_oro_media": "shop/gold_pile.png",
	"bolsa_oro_media": "shop/gold_bag.png",
	"cofre_oro_medio": "shop/gold_chest.png",
	"cofre_oro_grande": "shop/gold_chest.png",
	"recarga_energia_gratuita": "icons/energy.png",
	"recarga_energia_media": "shop/energy_bottle.png",
	"recarga_energia_grande": "shop/energy_bottles.png",
	"recarga_esencia_baja": "shop/essence_small.png",
	"recarga_esencia_media": "shop/essence_medium.png",
	"recarga_esencia_grande": "shop/essence_large.png",
	"reloj_arena_1": "acelerador_run.png",
	"reloj_arena_3": "acelerador_run.png",
	"reloj_arena_5": "acelerador_run.png",
	"baul_comun": "shop/chest_common.png",
	"baul_epico": "shop/chest_epic.png",
}

## Kit art for an offer; keeps the old text label if the file is missing.
## The art is small pixel art (~55 px): scaled up with nearest filtering.
func _art_node(offer_id: String, fallback: Label, height: float) -> Control:
	var path := ART_DIR + str(OFFER_ART.get(offer_id, ""))
	if path == "" or not ResourceLoader.exists(path):
		return fallback
	var glow_color := TURQ if offer_id.contains("energia") else (UiTheme.PURPLE if offer_id.contains("epico") or offer_id.contains("esencia") or offer_id.contains("gemas") else GOLD)
	var rect := _GlowRect.new()
	rect.glow = glow_color
	rect.texture = load(path) as Texture2D
	# Small pixel art stays sharp; big art (shrunk a lot) is smoothed instead.
	rect.texture_filter = UiTheme.filter_for(rect.texture, height)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(0, height)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

func _card_base(min_size: Vector2) -> PanelContainer:
	var card := PanelContainer.new(); card.custom_minimum_size = min_size; card.mouse_filter = Control.MOUSE_FILTER_PASS
	var style := StyleBoxFlat.new(); style.bg_color = PANEL; style.border_color = BORDER; style.set_border_width_all(3); style.set_corner_radius_all(UiTheme.CORNER); style.content_margin_left = 5; style.content_margin_right = 5; style.content_margin_top = 5; style.content_margin_bottom = 5; card.add_theme_stylebox_override("panel", UiTheme.kit("panel_card", style, 10.0)); return card

func _product_card(offer: Dictionary, kind: String, index: int) -> Control:
	var card := _card_base(Vector2(0, 155)); card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 6); card.add_child(box)
	var art := Label.new(); art.text = str(offer.art); art.custom_minimum_size = Vector2(0, 62); art.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; art.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; art.add_theme_font_size_override("font_size", 14); art.add_theme_color_override("font_color", KIND_COLORS[kind]); box.add_child(_art_node(str(offer.get("id", "")), art, 62))
	var amount := Label.new(); amount.text = str(offer.amount); amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; amount.clip_text = true; amount.add_theme_font_size_override("font_size", 17); amount.add_theme_font_override("font", UiTheme.bold_font()); amount.add_theme_color_override("font_color", KIND_COLORS[kind]); box.add_child(amount)
	if kind == "RUNA DE ACELERACIÓN":
		amount.text = "%d runas" % int(offer.amount) # One line; the other kinds name the unit below.
	else:
		var unit := Label.new(); unit.text = kind.to_lower(); unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; unit.add_theme_font_size_override("font_size", 12); unit.add_theme_color_override("font_color", UiTheme.TEXT_MUTED); box.add_child(unit)
	box.add_theme_constant_override("separation", 2)
	var is_usd := offer.has("usd")
	var is_free := not is_usd and int(offer.cost) == 0
	var already_claimed := is_free and GameState.claimed_free_offers.has("%s_%d" % ["coin" if kind == "MONEDAS" else "energy", index])
	var buy := Button.new(); buy.name = "Buy"
	buy.text = "RECLAMADO" if already_claimed else ("GRATIS" if is_free else str(int(offer.cost)))
	if not already_claimed and not is_free and not is_usd:
		_gem_icon(buy)
	if is_usd:
		# Once a day through a rewarded ad (when the offer has one), then USD.
		buy.text = "VER ANUNCIO" if GameState.is_ad_offer_pending(str(offer.id)) else Monetization.price_text(str(offer.id))
	buy.disabled = already_claimed
	buy.custom_minimum_size = Vector2(0, 36)
	if already_claimed:
		buy.add_theme_stylebox_override("disabled", UiTheme.slot(false, 6))
	if not already_claimed: UiTheme.apply_primary(buy, 6.0)
	buy.clip_text = true
	# Labels like "VER ANUNCIO" touch the nine-slice border at 14 px; prices ("USD 19,99") fit.
	buy.add_theme_font_size_override("font_size", 12 if buy.text.length() >= 10 else 14)
	if is_usd:
		_on_tap(buy, _buy_store_offer.bind(str(offer.id), buy))
	else:
		_on_tap(buy, _buy_product.bind(kind, index))
	box.add_child(buy)
	return card

var _ad_button: Button
## The line above the single hourglass card: GRATIS, or when the free one returns.
var _ad_note: Label
## Whether that card was built with the free (ad) button.
var _ad_card_free := false

## The single rune: first free for a rewarded ad; once taken, it is sold for
## gems until the two-day wait ends and the ad comes back.
func _hourglass_single_card() -> Control:
	_ad_card_free = GameState.hourglass_ad_seconds_left() <= 0
	var card := _card_base(Vector2(0, 155)); card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 2); card.add_child(box)
	var art := Label.new(); art.text = "x1"; art.custom_minimum_size = Vector2(0, 62); art.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; art.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; art.add_theme_color_override("font_color", GOLD); box.add_child(_art_node("reloj_arena_1", art, 62))
	var amount := Label.new(); amount.text = "1 runa"; amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; amount.add_theme_font_size_override("font_size", 17); amount.add_theme_font_override("font", UiTheme.bold_font()); amount.add_theme_color_override("font_color", GOLD); box.add_child(amount)
	_ad_button = Button.new(); _ad_button.name = "Buy"; _ad_button.custom_minimum_size = Vector2(0, 36); _ad_button.clip_text = true
	UiTheme.apply_primary(_ad_button, 6.0)
	if _ad_card_free:
		_ad_button.text = "VER ANUNCIO"
		_ad_button.add_theme_font_size_override("font_size", 12)
		_on_tap(_ad_button, _watch_hourglass_ad)
	else:
		_ad_button.text = str(GameState.HOURGLASS_GEM_COST)
		_gem_icon(_ad_button)
		_ad_button.add_theme_font_size_override("font_size", 14)
		_on_tap(_ad_button, _buy_hourglass_with_gems)
	box.add_child(_ad_button)
	_refresh_ad_button()
	return card

## Keeps the countdown current, and swaps the card back to the free ad the
## moment the wait ends.
func _refresh_ad_button() -> void:
	if not is_instance_valid(_ad_note) or Monetization.is_busy():
		return
	var left := GameState.hourglass_ad_seconds_left()
	if (left <= 0) != _ad_card_free:
		_rebuild()
		return
	if left <= 0:
		_ad_note.text = tr("GRATIS")
		_ad_note.add_theme_font_size_override("font_size", 13)
		_ad_note.add_theme_font_override("font", UiTheme.bold_font())
		_ad_note.add_theme_color_override("font_color", UiTheme.ACCENT)
		return
	var minutes := ceili(left / 60.0)
	var hours := minutes / 60
	var wait := ("%dd %02dh" % [hours / 24, hours % 24]) if hours >= 24 else ("%dh %02dm" % [hours, minutes % 60])
	_ad_note.text = tr("Gratis en %s") % wait
	_ad_note.add_theme_font_size_override("font_size", 11)
	_ad_note.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)

func _buy_hourglass_with_gems() -> void:
	if not GameState.buy_hourglass_with_gems():
		_show_toast("No tienes gemas suficientes", false)
		return
	_rebuild()

func _watch_hourglass_ad() -> void:
	if Monetization.is_busy():
		return
	_ad_button.disabled = true
	_ad_button.text = "..."
	Monetization.show_rewarded(GameState.HOURGLASS_AD_ID)

func _chest_card(chest: Dictionary, index: int) -> Control:
	var card := _card_base(Vector2(0, 260)); card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 7); card.add_child(box)
	var title := Label.new(); title.text = chest.title; title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_color_override("font_color", GOLD); UiTheme.style_title(title, 15, GOLD); box.add_child(title)
	var art := Label.new(); art.text = str(chest.art); art.custom_minimum_size = Vector2(0, 105); art.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; art.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; art.add_theme_font_size_override("font_size", 23); art.add_theme_color_override("font_color", TURQ if chest.art == "EPIC" else Color("a87955")); box.add_child(_art_node(str(chest.get("id", "")), art, 105))
	var rarity := Label.new(); rarity.text = " · ".join(chest.rarities); rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; rarity.add_theme_font_size_override("font_size", 13); rarity.add_theme_color_override("font_color", UiTheme.TEXT_MUTED); rarity.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; box.add_child(rarity)
	for count in [1, GameState.CHEST_BULK]:
		if count > 1:
			var off := Label.new(); off.text = "Abrir %d: %d %% menos" % [count, GameState.CHEST_BULK_DISCOUNT]; off.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; off.add_theme_font_size_override("font_size", 13); off.add_theme_color_override("font_color", TURQ); box.add_child(off)
		var buy := Button.new(); buy.name = "Buy%d" % count; buy.text = str(GameState.chest_price(index, count)); _gem_icon(buy); buy.custom_minimum_size = Vector2(0, 48); UiTheme.apply_primary(buy); _on_tap(buy, _buy_chests.bind(index, count)); box.add_child(buy)
	return card

func _gem_icon(button: Button) -> void:
	button.icon = load(ART_DIR + "icons/gem.png") as Texture2D
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 20)
	button.add_theme_constant_override("h_separation", 4)

## Real-money offer: some are claimed once a day for a rewarded ad, then it is a
## store purchase. The result arrives in _on_store_finished.
func _buy_store_offer(offer_id: String, button: Button) -> void:
	if Monetization.is_busy():
		return
	button.disabled = true
	button.text = "..."
	if GameState.is_ad_offer_pending(offer_id):
		Monetization.show_rewarded(offer_id)
	else:
		Monetization.buy(offer_id)

func _show_toast(message: String, success: bool) -> void:
	if message == "":
		return
	var toast := Label.new()
	toast.text = message
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.add_theme_color_override("font_color", UiTheme.GOLD if success else UiTheme.TEXT)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_size_override("font_size", 16)
	toast.add_theme_color_override("font_outline_color", Color("0a0612"))
	toast.add_theme_constant_override("outline_size", 8)
	toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast.offset_left = -160.0; toast.offset_right = 160.0
	toast.offset_top = -210.0; toast.offset_bottom = -150.0
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast)
	if not success:
		SfxPlayer.play("economy/purchase_failed.wav", false)
	var tween := create_tween()
	tween.tween_interval(1.8)
	tween.tween_property(toast, "modulate:a", 0.0, 0.4)
	tween.tween_callback(toast.queue_free)

func _buy_product(kind: String, index: int) -> void:
	if kind == "MONEDAS":
		GameState.buy_coin_offer(index)
	elif kind == "RUNA DE ACELERACIÓN":
		if not GameState.buy_hourglass_offer(index):
			_show_toast("No tienes gemas suficientes", false)
			return
	else:
		GameState.buy_energy_offer(index)
	_rebuild()

## Opens one baúl (or CHEST_BULK at once) and shows what came out; without
## enough gems it says so instead of doing nothing.
func _buy_chests(index: int, count: int) -> void:
	if index < 0 or index >= GameState.CHEST_TIERS.size():
		return
	if GameState.gems < GameState.chest_price(index, count):
		_show_toast("No tienes gemas suficientes", false)
		return
	var items: Array = GameState.open_chests_with_gems(index, count)
	if items.is_empty():
		_show_toast("No se pudo abrir el baúl", false)
		return
	SfxPlayer.play("economy/chest_open.wav", false)
	_show_chest_reward(str(GameState.CHEST_TIERS[index].title), items)

## Full-screen overlay with what came out. One item: its picture on a rarity
## frame, name, rarity and slot, and its stats. Several: all of them in a
## grid, best first, and the details of the one tapped. CONTINUAR (or a tap
## outside the card) closes it, VER EN EQUIPO goes to the backpack.
func _show_chest_reward(chest_title: String, items: Array) -> void:
	items = items.duplicate()
	items.sort_custom(func(a, b): return EquipmentCatalog.rarity_index(str(a.rarity)) > EquipmentCatalog.rarity_index(str(b.rarity)))
	var best: Dictionary = items[0]
	var overlay := Control.new()
	overlay.name = "ChestReward"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			overlay.queue_free())
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(300, 0)
	var style := UiTheme.panel(EquipmentCatalog.RARITY_COLORS.get(str(best.get("rarity", "common")), UiTheme.TEXT), UiTheme.CORNER, 3)
	style.content_margin_left = 18; style.content_margin_right = 18
	style.content_margin_top = 16; style.content_margin_bottom = 16
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	box.add_child(_reward_label(chest_title, 14, UiTheme.TEXT_MUTED))
	var heading := _reward_label("BAÚL ABIERTO" if items.size() == 1 else "%d BAÚLES ABIERTOS" % items.size(), 22, GOLD)
	UiTheme.style_title(heading, 22, GOLD)
	box.add_child(heading)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 8)
	if items.size() > 1:
		# Room for the tallest item, so the card doesn't jump between taps.
		details.custom_minimum_size = Vector2(0, 130)
		var grid := GridContainer.new()
		grid.columns = 5
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(grid)
		for item: Dictionary in items:
			var cell := EquipmentSlot.new()
			cell.custom_minimum_size = Vector2(52, 52)
			cell.set_item(EquipmentCatalog.icon(item), str(item.get("rarity", "common")))
			cell.pressed.connect(_fill_item_details.bind(details, item))
			grid.add_child(cell)
	else:
		var slot_row := CenterContainer.new()
		box.add_child(slot_row)
		var slot := EquipmentSlot.new()
		slot.custom_minimum_size = Vector2(96, 96)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.set_item(EquipmentCatalog.icon(best), str(best.get("rarity", "common")))
		slot_row.add_child(slot)
	box.add_child(details)
	_fill_item_details(details, best)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	box.add_child(buttons)
	var to_backpack := Button.new()
	to_backpack.text = "VER EN EQUIPO"
	to_backpack.custom_minimum_size = Vector2(0, 46)
	to_backpack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.apply_secondary(to_backpack, 8.0)
	to_backpack.pressed.connect(func():
		overlay.queue_free()
		var main_layout := UiTheme.main_layout(self)
		if main_layout:
			main_layout.navigate_to(&"inventory"))
	buttons.add_child(to_backpack)
	var close := Button.new()
	close.text = "CONTINUAR"
	close.custom_minimum_size = Vector2(0, 46)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.apply_primary(close, 8.0)
	close.pressed.connect(overlay.queue_free)
	buttons.add_child(close)
	# Small pop-in so the reveal reads as a reward, not a dialog.
	card.pivot_offset = Vector2(150, 160)
	card.scale = Vector2(0.85, 0.85)
	card.modulate.a = 0.0
	var tween := card.create_tween().set_parallel()
	tween.tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "modulate:a", 1.0, 0.15)

## Name, rarity, slot and stats of one item, replacing what `details` showed.
func _fill_item_details(details: VBoxContainer, item: Dictionary) -> void:
	for child in details.get_children():
		details.remove_child(child)
		child.queue_free()
	var rarity := str(item.get("rarity", "common"))
	var rarity_color: Color = EquipmentCatalog.RARITY_COLORS.get(rarity, UiTheme.TEXT)
	var item_name := _reward_label(str(item.get("name", "")), 18, rarity_color)
	item_name.add_theme_font_override("font", UiTheme.bold_font())
	details.add_child(item_name)
	details.add_child(_reward_label("%s · %s" % [str(EquipmentCatalog.RARITY_LABELS.get(rarity, "")),
		str(EquipmentCatalog.TYPE_LABELS.get(str(item.get("equipment_type", "")), ""))], 13, rarity_color))
	var level := int(item.get("level", 1))
	var main: Dictionary = item.get("main", {})
	if not main.is_empty():
		details.add_child(_reward_label(EquipmentCatalog.stat_text(str(main.stat), EquipmentCatalog.value_at(float(main.base), level, str(main.stat))), 16, UiTheme.TEXT))
	for sub: Dictionary in item.get("subs", []):
		details.add_child(_reward_label(EquipmentCatalog.stat_text(str(sub.stat), EquipmentCatalog.value_at(float(sub.base), level, str(sub.stat))), 13, UiTheme.TEXT_MUTED))

func _reward_label(text_value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

## Product art with a soft halo behind it so it pops off the dark card.
class _GlowRect extends TextureRect:
	var glow := Color.WHITE
	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) * 0.55
		for k in 5:
			draw_circle(c, r * (1.0 - k * 0.16), Color(glow, 0.05))
