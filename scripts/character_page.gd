extends Control
class_name CharacterPage

signal species_selected(species_index: int)
signal unlock_requested
signal cosmetic_requested
signal custom_color_requested
signal custom_color_previewed(color: Color)
signal custom_color_committed(color: Color)
signal special_effect_requested
signal back_requested
signal next_requested

const SLOT := preload("res://scenes/ui/species_slot.tscn")
const PreviewScript := preload("res://scripts/creature_preview.gd")

@onready var inventory: GridContainer = $Inventory
@onready var preview: PreviewScript = $Stage/Preview
@onready var name_label: Label = $Stage/Name
@onready var details: Label = $Stage/Details
@onready var balance_label: Label = $Balance
@onready var unlock_button: Button = $Actions/Unlock
@onready var owned_actions: VBoxContainer = $Actions/OwnedActions
@onready var cosmetic_button: Button = $Actions/OwnedActions/Colors/Cosmetic
@onready var custom_button: Button = $Actions/OwnedActions/Colors/Custom
@onready var color_picker: ColorPickerButton = $Actions/OwnedActions/Colors/CustomColor
@onready var special_effect_button: Button = $Actions/OwnedActions/SpecialEffect
@onready var next_button: Button = $Next
@onready var notice: Label = $Actions/Notice

var _slots: Array[Button] = []
var _species_order: Array[int] = LevelData.PLAYABLE_SPECIES.duplicate()

func _ready() -> void:
	for species_index in range(LevelData.SPECIES.size()):
		if not _species_order.has(species_index):
			_species_order.append(species_index)
	for species_index in _species_order:
		var slot := SLOT.instantiate() as Button
		inventory.add_child(slot)
		(slot.get_node("Portrait") as PreviewScript).set_species(species_index)
		(slot.get_node("Name") as Label).text = LevelData.SPECIES[species_index]["name"]
		slot.pressed.connect(func() -> void: species_selected.emit(species_index))
		_slots.append(slot)
	unlock_button.pressed.connect(func() -> void: unlock_requested.emit())
	cosmetic_button.pressed.connect(func() -> void: cosmetic_requested.emit())
	custom_button.pressed.connect(custom_color_requested.emit)
	color_picker.color_changed.connect(custom_color_previewed.emit)
	color_picker.popup_closed.connect(func() -> void: custom_color_committed.emit(color_picker.color))
	special_effect_button.pressed.connect(func() -> void: special_effect_requested.emit())
	$Back.pressed.connect(func() -> void: back_requested.emit())
	next_button.pressed.connect(func() -> void: next_requested.emit())

func show_species(species_index: int, owned: Array[int], coins: int, price: int, color: Color, palette: int, effect_unlocked: bool, effect_equipped: bool, replacing_effect: bool) -> void:
	var is_owned := owned.has(species_index)
	for index in range(_slots.size()):
		var slot := _slots[index]
		var slot_species := _species_order[index]
		var selected := slot_species == species_index
		slot.set_pressed_no_signal(selected)
		var label := slot.get_node("Name") as Label
		var cost := slot.get_node("Cost") as Label
		var portrait := slot.get_node("Portrait") as PreviewScript
		var label_color := Color("#142749")
		label.modulate = label_color
		cost.modulate = label_color
		cost.text = "" if owned.has(slot_species) else tr("%d 金") % price
		portrait.modulate = Color.WHITE if owned.has(slot_species) or selected else Color(0.78, 0.79, 0.79)
		var species_name := tr(LevelData.SPECIES[slot_species]["name"])
		label.offset_right = -9.0 if owned.has(slot_species) else -42.0
		slot.tooltip_text = species_name if owned.has(slot_species) else tr("%s · %d 金币解锁") % [species_name, price]

	var species: Dictionary = LevelData.SPECIES[species_index]
	name_label.text = species["name"]
	details.text = tr("适宜节气  %s") % tr(species["season"])
	preview.set_species(species_index, color)
	balance_label.text = tr("%d 金币") % coins
	unlock_button.visible = not is_owned
	unlock_button.disabled = coins < price
	unlock_button.text = tr("解锁 · %d 金币") % price if coins >= price else tr("还差 %d 金币") % (price - coins)
	owned_actions.visible = is_owned
	cosmetic_button.text = tr("切换配色  %d / 3") % (palette + 1)
	if effect_equipped:
		special_effect_button.text = tr("已装备 · 隐匿 3 秒（卸下）")
	elif effect_unlocked:
		special_effect_button.text = tr("装备隐匿效果 · 替换当前特效") if replacing_effect else tr("装备隐匿效果")
	elif coins >= 100:
		special_effect_button.text = tr("解锁隐匿效果 · 100 金币")
	else:
		special_effect_button.text = tr("还差 %d 金币 · 解锁隐匿") % (100 - coins)
	special_effect_button.disabled = not effect_unlocked and coins < 100
	next_button.disabled = not is_owned
	notice.text = ""

func show_custom_color(owned: bool, balance: int, price: int, unlocked: bool, active: bool, color: Color) -> void:
	custom_button.visible = owned and not active
	custom_button.disabled = not unlocked and balance < price
	custom_button.text = tr("使用自定义") if unlocked else tr("自定义 · %d 金币") % price
	custom_button.tooltip_text = tr("同时解锁灯光与生物自定义配色")
	color_picker.visible = owned and active
	color_picker.color = color
	if active:
		cosmetic_button.text = tr("使用预设配色")
