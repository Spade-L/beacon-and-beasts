extends Control

signal palette_selected(index: int)
signal effect_selected(effect: String)
signal effect_unlock_requested
signal custom_unlock_requested
signal custom_color_previewed(color: Color)
signal custom_color_committed(color: Color)
signal back_requested
signal next_requested

const EFFECT_NAMES := {
	"": "无特效",
	"dust": "飘落灰尘",
	"petals": "樱花花瓣",
	"snow": "飘落雪花",
}
const PALETTE_NAMES := ["暖金", "冰蓝", "玫粉", "薄荷绿", "月白"]
const PreviewScript := preload("res://scripts/beacon_preview.gd")

@onready var preview: PreviewScript = $Preview
@onready var palette_options: OptionButton = %Palette
@onready var effect_options: OptionButton = %Effect
@onready var custom_button: Button = %UnlockCustom
@onready var color_picker: ColorPickerButton = %CustomColor
@onready var purchase: Button = %BuyEffect
@onready var notice: Label = %Notice
@onready var balance: Label = %Balance

var preview_effect := ""

func _ready() -> void:
	for palette_name: String in PALETTE_NAMES:
		palette_options.add_item(palette_name)
	palette_options.item_selected.connect(palette_selected.emit)
	for effect: String in EFFECT_NAMES:
		effect_options.add_item(EFFECT_NAMES[effect])
	effect_options.item_selected.connect(func(index: int) -> void: effect_selected.emit(EFFECT_NAMES.keys()[index]))
	purchase.pressed.connect(effect_unlock_requested.emit)
	custom_button.pressed.connect(custom_unlock_requested.emit)
	color_picker.color_changed.connect(custom_color_previewed.emit)
	color_picker.popup_closed.connect(func() -> void: custom_color_committed.emit(color_picker.color))
	%Back.pressed.connect(back_requested.emit)
	%Next.pressed.connect(next_requested.emit)

func set_active(active: bool) -> void:
	preview.set_active(active)
	if not active:
		color_picker.get_popup().hide()

func refresh(palette_index: int, unlocked: Array, coins: int, effect_price: int, custom_price: int, custom_unlocked: bool, color: Color) -> void:
	if custom_unlocked and palette_options.item_count == PALETTE_NAMES.size():
		palette_options.add_item(tr("自定义"))
	palette_options.select(palette_index)
	for index in range(effect_options.item_count):
		var effect: String = EFFECT_NAMES.keys()[index]
		var available := effect.is_empty() or unlocked.has(effect)
		var effect_name := tr(EFFECT_NAMES[effect])
		effect_options.set_item_text(index, effect_name if available else tr("%s · %d 金币") % [effect_name, effect_price])
	effect_options.select(EFFECT_NAMES.keys().find(preview_effect))
	balance.text = tr("%d 金币") % coins
	var locked_effect := not preview_effect.is_empty() and not unlocked.has(preview_effect)
	purchase.visible = locked_effect
	purchase.disabled = coins < effect_price
	purchase.text = tr("解锁并装备 · %d 金币") % effect_price if coins >= effect_price else tr("还差 %d 金币") % (effect_price - coins)
	custom_button.visible = not custom_unlocked
	custom_button.disabled = coins < custom_price
	custom_button.text = tr("解锁自定义配色 · %d 金币") % custom_price
	custom_button.tooltip_text = tr("同时解锁灯光与生物自定义配色")
	color_picker.visible = custom_unlocked and palette_index == PALETTE_NAMES.size()
	color_picker.color = color
