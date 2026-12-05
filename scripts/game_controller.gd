extends Node3D

enum ControlMode { KEYBOARD, GAMEPAD, TOUCH }

const LEVELS := LevelData.LEVELS
const CREATURE_UNLOCK_PRICE := 50
const EFFECT_UNLOCK_PRICE := 100
const FALL_EFFECT_PRICE := 50
const CUSTOM_COLOR_PRICE := 200
const BEACON_EFFECT := "beacon_slow"
const CREATURE_EFFECT := "creature_stealth"
const EFFECT_DESCRIPTIONS := {
	BEACON_EFFECT: "持续照中约 1.25 秒，速度降至平时的 20%。离开光圈后逐渐恢复。",
	CREATURE_EFFECT: "隐匿持续 3 秒，每局只能使用一次。隐匿时仍可被灯光照中并累计曝光。"
}
const ROULETTE_SPEED := 1.5
const ROULETTE_DURATION := 4.2 / ROULETTE_SPEED
const ROULETTE_CENTER_SCALE := 0.92
const PROGRESS_PATH := "user://progress.cfg"
const SETTINGS_PATH := "user://settings.cfg"
const LANGUAGES := ["zh_CN", "zh_TW", "en", "ja"]
const LANGUAGE_NAMES := ["简体中文", "繁體中文", "English", "日本語"]
const WINDOW_NAMES := ["全屏", "窗口化全屏", "窗口"]
const CAMERA_NAMES := ["移动鼠标", "按住左键拖动画面"]
const CONTROL_NAMES := ["键盘", "手柄", "屏幕"]
const STEALTH_READY_HINTS := ["隐匿就绪 · E", "隐匿就绪 · A", "隐匿就绪"]
const STEALTH_ACTION_HINTS := [" 按 E 隐匿 3 秒，每局限用一次。", " 按 A 隐匿 3 秒，每局限用一次。", " 点按隐匿按钮可隐匿 3 秒，每局限用一次。"]
const STICK_DEAD_ZONE := 0.19
const GAMEPAD_LOOK_SPEED := 610.0
const TouchControls := preload("res://scripts/touch_controls.gd")
const LATIN_FONT := preload("res://font/Bevan-2.ttf")
const CHINESE_FONT := preload("res://font/ZhanKuXiaoLOGOTi-2.otf")
const JAPANESE_FONT := preload("res://font/和風ぽっぷ.ttf")
const TRADITIONAL_CHINESE_FONT := preload("res://font/臺灣圓體-Regular.ttf")
const MAIN_MUSIC := preload("res://music/JUMP.wav")
const SELECTION_MUSIC := preload("res://music/badoink__chicken-loop.wav")
const VICTORY_MUSIC := preload("res://music/Victory Fanfare.wav")
const DRAW_MUSIC := preload("res://music/Farm Chase Aftermath.wav")
const DEFEAT_MUSIC := preload("res://music/Another Try.wav")
const QUARTER_MUSIC := [
	[preload("res://music/竹梢探头.wav"), preload("res://music/竹梢探头2.wav")],
	[preload("res://music/Haystack Dash.wav"), preload("res://music/Summer Farm Dash.wav")],
	[preload("res://music/Golden Orchard Chase.wav"), preload("res://music/Sneak Through the Garden.wav")],
	[preload("res://music/Searchlight over Drifts.wav"), preload("res://music/Searchlight over Drifts2.wav")],
]
const ROULETTE_CENTER_SOUND := preload("res://sound/hemplock__cute-bounce-jump.wav")
const ROUND_START_SOUND := preload("res://sound/artninja__garyqs_laser_ray_zap_singleshot.wav")
const GAME_FEEDBACK_SOUND := preload("res://audio/ui_select.wav")
const CREATURE_NAMES := ["Creature", "Creature2", "Creature3", "Creature4"]
const CharacterPageScript := preload("res://scripts/character_page.gd")
const MenuChaseScript := preload("res://scripts/menu_chase.gd")
const TimelineScript := preload("res://scripts/level_timeline.gd")
const DayCycleTimeline := preload("res://scripts/day_cycle_timeline.gd")
const FactionPageScript := preload("res://scripts/faction_page.gd")
const BeaconAppearancePage := preload("res://scripts/beacon_appearance_page.gd")
const OnlineSession := preload("res://scripts/online_session.gd")
const OnlineRoomPage := preload("res://scripts/online_room_page.gd")
const ModeSelectPage := preload("res://scripts/mode_select_page.gd")
enum RoundOutcome { BEACON_WIN, CREATURE_WIN, DRAW }

const NETWORK_TICK := 0.05
const RESPAWN_DELAYS := [3.0, 10.0, 30.0]
const ROUND_OUTCOME_MESSAGES := [
	"灯塔方胜利",
	"生物方胜利",
	"平局 · 恰好一半生物抵达农田",
]
const SQUAD_PALETTES := [
	[Color(0.18, 0.72, 0.82), Color(0.93, 0.40, 0.22), Color(0.57, 0.79, 0.27), Color(0.68, 0.40, 0.88)],
	[Color(0.25, 0.54, 0.86), Color(0.96, 0.67, 0.20), Color(0.87, 0.32, 0.42), Color(0.34, 0.76, 0.66)],
	[Color(0.36, 0.78, 0.63), Color(0.80, 0.43, 0.25), Color(0.50, 0.63, 0.90), Color(0.94, 0.57, 0.24)]
]
const BEACON_PALETTES := [
	[Color(0.90, 0.34, 0.20), Color(1.0, 0.84, 0.36)],
	[Color(0.22, 0.46, 0.74), Color(0.60, 0.90, 1.0)],
	[Color(0.55, 0.24, 0.66), Color(0.98, 0.62, 0.92)],
	[Color(0.20, 0.55, 0.42), Color(0.53, 1.0, 0.72)],
	[Color(0.47, 0.55, 0.62), Color(0.93, 0.96, 1.0)]
]

var role := "beacon"
var current_level := 0
var time_of_day := LevelData.DayPeriod.DAY
var running := false
var screen := "main"
var round_finished := false
var paused := false
var elapsed := 0.0
var time_left := 75.0
var score := 0
var coins := 120
var _round_coins := 0
var _escape_time := -1.0
var _round_result := ""
var _round_reward := 0
var combo := 0.0
var exposure := 0.0
var stamina := 1.0
var _appearance := {
	"beacon_palette": 0,
	"creature_palette": 0,
	"unlocked_fall_effects": [],
	"fall_effect": "",
	"custom_colors_unlocked": false,
	"beacon_custom_color": Color("#ffcf62"),
	"creature_custom_color": Color("#2eb8d1"),
}
var creature_kind := LevelData.PLAYABLE_SPECIES[0]
var _selected_species := LevelData.PLAYABLE_SPECIES[0]
var _owned_species := LevelData.PLAYABLE_SPECIES.duplicate()
var _unlocked_effects: Array[String] = []
var equipped_effect := ""
var camera_input_mode := 1
var _show_round_tips := true
var control_mode: ControlMode = ControlMode.TOUCH if OS.has_feature("mobile") else ControlMode.KEYBOARD
var _display_mode := 2
var _language := 0
var _online_message := ""
var _online_message_species := -1
var stealth_remaining := 0.0
var stealth_used := false
var _map_roulette: Tween
var _roulette_chapter := -1
var _roulette_order: Array[int] = []
var _online_clock := 0.0
var _online_slot := -1
var _online_focused := true
var _online_snapshot: Dictionary = {}
var _captures := PackedInt32Array()
var _respawn_at := PackedFloat64Array()
var _online_stamina := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
var _solo_role := "beacon"
var _solo_chapter := 0

@onready var world: WorldController = $World
@onready var beacon: BeaconController = $World/Beacon
@onready var role_camera: RoleCamera = $World/RoleCamera
@onready var map_camera: Camera3D = $World/MapCamera
@onready var menu_chase: MenuChaseScript = $MenuChase
@onready var faction_page: FactionPageScript = $HUD/Pages/FactionPage
@onready var settings_page: Control = $HUD/SettingsPage
@onready var music_player: AudioStreamPlayer = $MusicPlayer
@onready var _background_music: AudioStreamWAV = music_player.stream
@onready var _main_music_gap: Timer = $MainMusicGap
@onready var ui_sound_player: AudioStreamPlayer = $UISoundPlayer
@onready var event_sound_player: AudioStreamPlayer = $EventSoundPlayer
@onready var selection_sound_player: AudioStreamPlayer = $SelectionSoundPlayer
@onready var roulette_blur: CanvasLayer = $RouletteBlur
@onready var roulette_blur_material: ShaderMaterial = $RouletteBlur/Blur.material

var creatures: Array[CreatureController] = []
var creature_exposure: Array[float] = []
var light_slowdown: Array[float] = []
var creature_escaped: Array[bool] = []
var _ai_routes: Array[Vector2i] = []
var _ai_route_uses: Dictionary[Vector2i, int] = {}
var _last_opening_variants: Dictionary[int, int] = {}

@onready var main_menu_panel: Control = $HUD/Pages/MainMenuPage
@onready var mode_page: ModeSelectPage = $HUD/Pages/ModeSelectPage
@onready var character_panel: CharacterPageScript = $HUD/Pages/CharacterPage
@onready var beacon_appearance: BeaconAppearancePage = $HUD/Pages/BeaconAppearancePage
@onready var level_panel: Control = $HUD/Pages/LevelPage
@onready var timeline: TimelineScript = $HUD/Pages/LevelPage/Header/Timeline
@onready var time_of_day_timeline: DayCycleTimeline = $HUD/Pages/LevelPage/TimeOfDayPanel/TimeContent/TimeOfDayTimeline
@onready var level_name_label: Label = $HUD/Pages/LevelPage/Header/Chapter
@onready var level_desc_label: Label = $HUD/Pages/LevelPage/Footer/Summary
@onready var random_map_button: Button = $HUD/Pages/LevelPage/Header/RandomButton
@onready var level_start_button: Button = $HUD/Pages/LevelPage/Footer/StartButton
@onready var beacon_effect_button: Button = $HUD/Pages/LevelPage/Footer/EffectButton
@onready var map_balance_label: Label = $HUD/Pages/LevelPage/Header/Balance
@onready var game_hud: Control = $HUD/GameHUD
@onready var touch_controls: TouchControls = $HUD/GameHUD/TouchControls
@onready var online: OnlineSession = $OnlineSession
@onready var room: OnlineRoomPage = $HUD/Pages/OnlineRoomPage
@onready var leave_online_dialog: ConfirmationDialog = $HUD/LeaveOnlineDialog
@onready var game_role_label: Label = $HUD/GameHUD/RolePanel/RoleLabel
@onready var game_level_label: Label = $HUD/GameHUD/RolePanel/LevelLabel
@onready var score_label: Label = $HUD/GameHUD/StatusPanel/ScoreLabel
@onready var coins_label: Label = $HUD/GameHUD/StatusPanel/CoinsLabel
@onready var timer_label: Label = $HUD/GameHUD/StatusPanel/TimerLabel
@onready var condition_label: Label = $HUD/GameHUD/StatusPanel/ConditionLabel
@onready var result_label: Label = $HUD/GameHUD/ResultLabel
@onready var hint_label: Label = $HUD/GameHUD/HintLabel
@onready var pause_button: Button = $HUD/GameHUD/PauseButton
@onready var modal_backdrop: Control = $HUD/ModalBackdrop
@onready var pause_menu: PanelContainer = $HUD/PauseMenu
@onready var resume_button: Button = $HUD/PauseMenu/Actions/Resume
@onready var round_results: Control = $HUD/RoundResults
@onready var results_settings_button: Button = round_results.get_node("%Settings")
@onready var settings_back_button: Button = $HUD/SettingsPage/Panel/BackButton
@onready var finish_button: Button = $HUD/GameHUD/FinishButton
@onready var ability_label: Label = $HUD/GameHUD/AbilityLabel
@onready var ability_panel: Panel = $HUD/GameHUD/AbilityPanel
@onready var music_slider: HSlider = $HUD/SettingsPage/Panel/MusicSlider
@onready var sfx_slider: HSlider = $HUD/SettingsPage/Panel/SfxSlider
@onready var window_option: OptionButton = $HUD/SettingsPage/Panel/WindowOption
@onready var round_tips_toggle: CheckButton = $HUD/SettingsPage/Panel/RoundTipsToggle
@onready var control_option: OptionButton = $HUD/SettingsPage/Panel/ControlOption
@onready var camera_option: OptionButton = $HUD/SettingsPage/Panel/CameraOption
@onready var language_option: OptionButton = $HUD/SettingsPage/Panel/LanguageOption
@onready var _game_font: FontVariation = preload("res://font/game_font.tres")
@onready var music_value: Label = $HUD/SettingsPage/Panel/MusicValue
@onready var sfx_value: Label = $HUD/SettingsPage/Panel/SfxValue

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_load_settings()
	_setup_settings_options()
	for music: AudioStreamWAV in [_background_music, SELECTION_MUSIC]:
		music.loop_mode = AudioStreamWAV.LOOP_FORWARD
		music.loop_end = roundi(music.get_length() * music.mix_rate)
	music_player.finished.connect(_on_music_finished)
	_main_music_gap.timeout.connect(_update_screen_music)
	_load_progress()
	_connect_ui()
	for index in range(CREATURE_NAMES.size()):
		creatures.append(world.get_node(CREATURE_NAMES[index]) as CreatureController)
	_setup_squad()
	_apply_level_visuals()
	_reset_round()
	_set_screen("main")
	get_viewport().size_changed.connect(_fit_map_camera)
	_fit_map_camera()

func _process(delta: float) -> void:
	if running and not online.in_round:
		_update_gamepad_camera(delta)
		_advance_round(delta)
	elif running and not online.is_host():
		_render_online_snapshot(delta)
	_update_camera(delta)

func _physics_process(delta: float) -> void:
	if not online.in_round or not running:
		return
	_update_gamepad_camera(delta)
	var direction := role_camera.movement_direction(_movement_input()) if _online_focused and not leave_online_dialog.visible else Vector3.ZERO
	_online_clock += delta
	var network_tick := _online_clock >= NETWORK_TICK - 0.00001
	if network_tick:
		_online_clock = maxf(0.0, _online_clock - NETWORK_TICK)
	if online.is_host() or network_tick:
		online.send_input(direction)
	if online.is_host():
		_advance_round(delta)
		if running and network_tick:
			online.send_snapshot(_capture_online_state())

func _advance_round(delta: float) -> void:
	delta = minf(delta, time_left)
	elapsed += delta
	time_left = maxf(0.0, time_left - delta)
	_update_ability_timers(delta)
	_update_round(delta)
	_update_round_outcome()
	_update_hud()

func _connect_ui() -> void:
	$HUD/Pages/MainMenuPage/StartButton.pressed.connect(_on_main_start_pressed)
	mode_page.mode_chosen.connect(_on_mode_chosen)
	mode_page.back_requested.connect(_set_screen.bind("main"))
	$HUD/Pages/MainMenuPage/SettingsButton.pressed.connect(_on_settings_pressed)
	$HUD/Pages/MainMenuPage/ExitButton.pressed.connect(_on_exit_pressed)
	faction_page.faction_chosen.connect(_on_faction_chosen)
	faction_page.back_requested.connect(_on_faction_back_pressed)
	settings_back_button.pressed.connect(_on_settings_back_pressed)
	music_slider.value_changed.connect(_on_music_volume_changed)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	_update_volume_labels()
	window_option.item_selected.connect(_on_window_mode_selected)
	control_option.item_selected.connect(_on_control_mode_selected)
	round_tips_toggle.toggled.connect(_on_round_tips_toggled)
	camera_option.item_selected.connect(_on_camera_mode_selected)
	touch_controls.camera_dragged.connect(role_camera.orbit_mouse)
	touch_controls.stealth_pressed.connect(_activate_creature_stealth)
	touch_controls.tips_confirmed.connect(_dismiss_round_tips)
	language_option.item_selected.connect(_on_language_selected)
	character_panel.species_selected.connect(_on_species_selected)
	character_panel.unlock_requested.connect(_on_unlock_requested)
	character_panel.cosmetic_requested.connect(_on_cosmetic_pressed)
	character_panel.custom_color_requested.connect(_on_creature_custom_requested)
	character_panel.custom_color_previewed.connect(_preview_creature_custom_color)
	character_panel.custom_color_committed.connect(_commit_creature_custom_color)
	character_panel.special_effect_requested.connect(_on_special_effect_pressed.bind(CREATURE_EFFECT))
	character_panel.back_requested.connect(_on_character_back_pressed)
	character_panel.next_requested.connect(_on_character_next_pressed)
	timeline.chapter_changed.connect(_on_chapter_selected)
	timeline.selection_interacted.connect(_play_selection_sound)
	time_of_day_timeline.period_selected.connect(_on_time_of_day_selected)
	time_of_day_timeline.selection_interacted.connect(_play_selection_sound)
	random_map_button.pressed.connect(_on_random_map_pressed)
	beacon_appearance.palette_selected.connect(_on_beacon_palette_selected)
	beacon_appearance.effect_selected.connect(_on_fall_effect_selected)
	beacon_appearance.effect_unlock_requested.connect(_on_fall_effect_unlock_requested)
	beacon_appearance.custom_unlock_requested.connect(_unlock_custom_colors.bind(true))
	beacon_appearance.custom_color_previewed.connect(_preview_beacon_custom_color)
	beacon_appearance.custom_color_committed.connect(_commit_beacon_custom_color)
	beacon_appearance.back_requested.connect(_on_beacon_appearance_back_pressed)
	beacon_appearance.next_requested.connect(_set_screen.bind("level"))
	beacon_effect_button.pressed.connect(_on_special_effect_pressed.bind(BEACON_EFFECT))
	$HUD/Pages/LevelPage/Footer/BackButton.pressed.connect(_on_level_back_pressed)
	level_start_button.pressed.connect(_on_start_pressed)
	pause_button.pressed.connect(_on_game_menu_pressed)
	resume_button.pressed.connect(_on_pause_pressed)
	$HUD/PauseMenu/Actions/Settings.pressed.connect(_on_settings_pressed)
	$HUD/PauseMenu/Actions/MainMenu.pressed.connect(_on_abandon_round_pressed)
	$HUD/PauseMenu/Actions/Exit.pressed.connect(func() -> void: get_tree().quit())
	finish_button.pressed.connect(_on_finish_pressed)
	results_settings_button.pressed.connect(_on_settings_pressed)
	round_results.get_node("%ChooseFaction").pressed.connect(_leave_round_results.bind("faction"))
	round_results.get_node("%ChooseCharacter").pressed.connect(_on_results_character_pressed)
	round_results.get_node("%MainMenu").pressed.connect(_leave_round_results.bind("main"))
	room.host_button.pressed.connect(_host_online_room)
	room.join_button.pressed.connect(_join_online_room)
	room.address.text_submitted.connect(func(_address: String) -> void: _join_online_room())
	room.slots.item_selected.connect(_select_online_slot)
	room.maps.item_selected.connect(online.select_chapter)
	room.time_options.item_selected.connect(online.select_time_of_day)
	room.ready_button.pressed.connect(_toggle_online_ready)
	room.start_button.pressed.connect(online.start_round)
	room.leave_button.pressed.connect(_leave_online_room)
	leave_online_dialog.confirmed.connect(_leave_online_room)
	leave_online_dialog.visibility_changed.connect(_sync_round_input)
	online.lobby_changed.connect(_refresh_online_room)
	online.connection_lost.connect(_on_online_connection_lost)
	online.round_started.connect(_start_online_round)
	online.snapshot_received.connect(_receive_online_snapshot)
	online.round_ended.connect(_finish_online_round)
	online.returned_to_room.connect(_return_to_online_room)
	online.slot_vacated.connect(_on_online_slot_vacated)
	for button: Button in $HUD.find_children("*", "Button", true, false):
		if button in [level_start_button, faction_page.left_button, faction_page.right_button, $HUD/Pages/MainMenuPage/ExitButton] or character_panel.inventory.is_ancestor_of(button):
			continue
		button.pressed.connect(_play_ui_sound, CONNECT_DEFERRED)
	sfx_slider.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			_play_ui_sound()
	)

func _load_settings() -> void:
	var settings := ConfigFile.new()
	for label: String in CONTROL_NAMES:
		control_option.add_item(label)
	if settings.load(SETTINGS_PATH) == OK:
		control_mode = clampi(int(settings.get_value("controls", "input_mode", control_mode)), ControlMode.KEYBOARD, ControlMode.TOUCH) as ControlMode
		_show_round_tips = bool(settings.get_value("controls", "show_round_tips", true))
		var music: Variant = settings.get_value("audio", "music", 75.0)
		var sfx: Variant = settings.get_value("audio", "sfx", 85.0)
		camera_input_mode = clampi(int(settings.get_value("controls", "camera_mode", 1)), 0, 1)
		_display_mode = clampi(int(settings.get_value("display", "window_mode", 2)), 0, 2)
		var language: Variant = settings.get_value("general", "language", LANGUAGES[0])
		_language = maxi(0, LANGUAGES.find(language))
		music_slider.set_value_no_signal(float(music))
		sfx_slider.set_value_no_signal(float(sfx))
	_set_bus_volume("Music", music_slider.value)
	_set_bus_volume("SFX", sfx_slider.value)
	_apply_window_mode(_display_mode)
	_apply_language()

func _setup_settings_options() -> void:
	window_option.select(_display_mode)
	camera_option.select(camera_input_mode)
	control_option.select(control_mode)
	round_tips_toggle.set_pressed_no_signal(_show_round_tips)
	camera_option.disabled = control_mode != ControlMode.KEYBOARD
	# Keep the names readable in their own language while browsing the list.
	language_option.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for language_name: String in LANGUAGE_NAMES:
		language_option.add_item(language_name)
	language_option.select(_language)

func _set_bus_volume(bus_name: String, percent: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	var normalized := clampf(percent / 100.0, 0.0, 1.0)
	AudioServer.set_bus_mute(bus_index, normalized <= 0.0001)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(normalized, 0.0001)))

func _save_settings() -> void:
	var settings := ConfigFile.new()
	settings.set_value("audio", "music", music_slider.value)
	settings.set_value("audio", "sfx", sfx_slider.value)
	settings.set_value("controls", "camera_mode", camera_input_mode)
	settings.set_value("controls", "input_mode", control_mode)
	settings.set_value("controls", "show_round_tips", _show_round_tips)
	settings.set_value("display", "window_mode", _display_mode)
	settings.set_value("general", "language", LANGUAGES[_language])
	var error := settings.save(SETTINGS_PATH)
	if error != OK:
		push_warning("Unable to save game settings.")

func _apply_window_mode(mode: int) -> void:
	match mode:
		0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func _on_music_volume_changed(value: float) -> void:
	music_value.text = "%d%%" % roundi(value)
	_set_bus_volume("Music", value)
	_save_settings()

func _on_sfx_volume_changed(value: float) -> void:
	sfx_value.text = "%d%%" % roundi(value)
	_set_bus_volume("SFX", value)
	_save_settings()

func _update_volume_labels() -> void:
	music_value.text = "%d%%" % roundi(music_slider.value)
	sfx_value.text = "%d%%" % roundi(sfx_slider.value)

func _on_window_mode_selected(index: int) -> void:
	_display_mode = index
	_apply_window_mode(index)
	_save_settings()

func _on_camera_mode_selected(index: int) -> void:
	camera_input_mode = index
	_sync_round_input()
	_save_settings()

func _on_control_mode_selected(index: int) -> void:
	control_mode = index as ControlMode
	camera_option.disabled = control_mode != ControlMode.KEYBOARD
	_sync_round_input()
	_update_hud()
	_save_settings()

func _on_round_tips_toggled(enabled: bool) -> void:
	_show_round_tips = enabled
	if not enabled:
		_dismiss_round_tips()
	_save_settings()

func _dismiss_round_tips() -> void:
	hint_label.hide()
	touch_controls.set_tips_visible(false)

func _on_language_selected(index: int) -> void:
	if index < 0 or index >= LANGUAGES.size():
		return
	_language = index
	_apply_language()
	_apply_level_visuals()
	_update_hud()
	_save_settings()

func _apply_language() -> void:
	var locale: String = LANGUAGES[_language]
	match locale:
		"zh_TW":
			_game_font.base_font = TRADITIONAL_CHINESE_FONT
			_game_font.fallbacks = [CHINESE_FONT, JAPANESE_FONT, LATIN_FONT]
		"ja":
			_game_font.base_font = JAPANESE_FONT
			_game_font.fallbacks = [LATIN_FONT, CHINESE_FONT, TRADITIONAL_CHINESE_FONT]
		_:
			_game_font.base_font = LATIN_FONT
			_game_font.fallbacks = [CHINESE_FONT, TRADITIONAL_CHINESE_FONT, JAPANESE_FONT]
	TranslationServer.set_locale(locale)
	for index in range(WINDOW_NAMES.size()):
		window_option.set_item_text(index, tr(WINDOW_NAMES[index]))
	for index in range(CAMERA_NAMES.size()):
		camera_option.set_item_text(index, tr(CAMERA_NAMES[index]))
	for index in range(CONTROL_NAMES.size()):
		control_option.set_item_text(index, tr(CONTROL_NAMES[index]))
	get_window().title = tr("灯照到了！")
	leave_online_dialog.title = tr("离开联机")
	leave_online_dialog.ok_button_text = tr("离开")
	leave_online_dialog.cancel_button_text = tr("取消")
	var title_font: Font = [CHINESE_FONT, TRADITIONAL_CHINESE_FONT, LATIN_FONT, JAPANESE_FONT][_language]
	var title_size := 78 if locale in ["en", "ja"] else 125
	var title_lines := tr("灯照\n到了！").split("\n", false, 1)
	for index in range(title_lines.size()):
		var line: Label = main_menu_panel.get_node("Title").get_child(index)
		line.add_theme_font_override("font", title_font)
		line.add_theme_font_size_override("font_size", title_size)
		line.text = title_lines[index]
	timeline.queue_redraw()
	time_of_day_timeline.queue_redraw()
	if round_finished and not _round_result.is_empty():
		_update_round_results()

func _on_main_start_pressed() -> void:
	_set_screen("mode")

func _on_mode_chosen(mode: String) -> void:
	_play_ui_sound()
	if mode == "solo":
		faction_page.set_selected("creature")
		_set_screen("faction")
	elif mode == "online":
		_set_screen("online")

func _on_settings_pressed() -> void:
	if paused:
		pause_menu.hide()
		settings_back_button.text = "返回暂停菜单"
	elif round_results.visible:
		round_results.hide()
		modal_backdrop.show()
		settings_back_button.text = "返回结算"
	else:
		_set_screen("settings")
		return
	settings_page.show()
	settings_back_button.grab_focus()

func _on_settings_back_pressed() -> void:
	if paused:
		settings_page.hide()
		pause_menu.show()
		resume_button.grab_focus()
	elif screen == "game" and round_finished:
		settings_page.hide()
		modal_backdrop.hide()
		round_results.show()
		results_settings_button.grab_focus()
	else:
		_set_screen("main")

func _on_exit_pressed() -> void:
	$HUD/Pages/MainMenuPage/ExitButton.disabled = true
	_play_ui_sound()
	await get_tree().create_timer(ui_sound_player.stream.get_length()).timeout
	get_tree().quit()

func _on_faction_back_pressed() -> void:
	_set_screen("mode")

func _on_faction_chosen(chosen_role: String) -> void:
	_play_ui_sound()
	role = chosen_role
	if role == "creature":
		_selected_species = creature_kind
		_set_screen("character")
	else:
		_setup_squad()
		_set_screen("beacon_appearance")

func _play_ui_sound() -> void:
	ui_sound_player.play()

func _play_event_sound(sound: AudioStream) -> void:
	if event_sound_player.stream != sound:
		event_sound_player.stream = sound
	event_sound_player.play()

func _play_selection_sound() -> void:
	selection_sound_player.stop()
	selection_sound_player.play()

func _update_screen_music() -> void:
	var music := _background_music
	match screen:
		"main":
			if not _main_music_gap.is_stopped():
				return
			music = MAIN_MUSIC
		"mode", "faction", "online":
			music = SELECTION_MUSIC
		"game":
			return
	if screen != "main":
		_main_music_gap.stop()
	if music_player.stream != music:
		music_player.stream = music
	if not music_player.playing:
		music_player.play()

func _on_music_finished() -> void:
	if screen == "main" and music_player.stream == MAIN_MUSIC:
		_main_music_gap.start()

func _set_screen(next_screen: String) -> void:
	if next_screen != "level" and _map_roulette != null:
		_map_roulette.kill()
		_end_map_roulette(false)
	if screen != next_screen and screen in ["character", "level"]:
		event_sound_player.stop()
		selection_sound_player.stop()
	screen = next_screen
	_update_screen_music()
	main_menu_panel.visible = screen == "main"
	mode_page.visible = screen == "mode"
	faction_page.visible = screen == "faction"
	faction_page.set_preview_active(screen == "faction")
	settings_page.visible = screen == "settings"
	round_results.hide()
	modal_backdrop.visible = screen == "settings"
	settings_back_button.text = "返回主菜单"
	room.visible = screen == "online"
	character_panel.visible = screen == "character"
	beacon_appearance.visible = screen == "beacon_appearance"
	beacon_appearance.set_active(screen == "beacon_appearance")
	level_panel.visible = screen == "level"
	game_hud.visible = screen == "game"
	menu_chase.set_active(screen in ["main", "settings"])
	world.visible = screen == "level" or screen == "game"
	beacon.light_rig.visible = screen == "game" or (screen == "level" and role == "beacon")
	for animal in creatures:
		animal.visible = screen == "game"
	if screen == "character":
		_refresh_character_page()
	elif screen == "beacon_appearance":
		beacon_appearance.preview_effect = _appearance["fall_effect"]
		beacon_appearance.notice.text = ""
		_refresh_beacon_appearance()
	elif screen == "level":
		map_camera.make_current()
		time_of_day_timeline.set_period(time_of_day)
		beacon_effect_button.visible = role == "beacon"
		_update_effect_selection()
	elif screen == "game":
		role_camera.make_current()
	elif screen == "online":
		room.refresh(online)
	_sync_effect_visuals()
	if screen != "game":
		if paused:
			_set_solo_paused(false)
		running = false
		_stop_round_audio()
	_sync_round_input()
	_update_hud()
	_update_camera(0.0)
	if control_mode == ControlMode.GAMEPAD:
		_focus_current_menu()

func _round_input_active() -> bool:
	return screen == "game" and running and _online_focused and not leave_online_dialog.visible

func _sync_round_input() -> void:
	var active := _round_input_active()
	var touch_mode := control_mode == ControlMode.TOUCH
	touch_controls.set_active(active and touch_mode)
	touch_controls.set_tips_visible(active and touch_mode and hint_label.visible)
	hint_label.offset_left = 16.0
	hint_label.offset_right = -184.0 if touch_mode else -16.0
	if active and control_mode == ControlMode.KEYBOARD and camera_input_mode == 0:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _focus_current_menu() -> void:
	var target: Control
	if settings_page.visible:
		target = control_option
	elif round_results.visible:
		target = round_results.get_node("%ChooseFaction")
	else:
		match screen:
			"main": target = $HUD/Pages/MainMenuPage/StartButton
			"online": target = room.join_button
			"character": target = character_panel.inventory.get_child(0)
			"beacon_appearance": target = $HUD/Pages/BeaconAppearancePage/Options/Palette
			"level": target = level_start_button
			_: return
	if target.is_visible_in_tree():
		target.grab_focus()

func _gamepad_stick(joypad: int, x_axis: JoyAxis, y_axis: JoyAxis) -> Vector2:
	var stick := Vector2(Input.get_joy_axis(joypad, x_axis), Input.get_joy_axis(joypad, y_axis)).limit_length()
	var strength := maxf(0.0, (stick.length() - STICK_DEAD_ZONE) / (1.0 - STICK_DEAD_ZONE))
	return stick.normalized() * strength

func _update_gamepad_camera(delta: float) -> void:
	if control_mode != ControlMode.GAMEPAD or not _round_input_active():
		return
	for joypad in Input.get_connected_joypads():
		var look := _gamepad_stick(joypad, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
		if not look.is_zero_approx():
			role_camera.orbit_mouse(look * GAMEPAD_LOOK_SPEED * delta)
			return

func _update_camera(delta: float) -> void:
	if screen != "game" or paused:
		return
	var focus_creature := creatures[maxi(0, _online_slot - 1)] if online.in_round else creatures[0]
	role_camera.update_role_view(
		role,
		beacon.light_rig.global_position,
		focus_creature.global_position,
		delta
	)

func _fit_map_camera(zoom := 1.0) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := viewport_size.x / maxf(viewport_size.y, 1.0)
	var ground_size := (world.farm_ground.mesh as PlaneMesh).size
	map_camera.size = maxf(ground_size.y * 1.56, ground_size.x * 1.12 / maxf(aspect, 0.01)) * zoom
	var center := world.farm_ground.position
	map_camera.position.x = center.x
	map_camera.position.z = center.z - map_camera.size * 0.02

func _reset_round() -> void:
	elapsed = 0.0
	time_left = 75.0
	score = 0
	_round_coins = 0
	_captures.resize(creatures.size())
	_captures.fill(0)
	_respawn_at.resize(creatures.size())
	_respawn_at.fill(0.0)
	_escape_time = -1.0
	_round_result = ""
	_round_reward = 0
	hint_label.visible = _show_round_tips
	combo = 0.0
	exposure = 0.0
	stamina = 1.0
	round_finished = false
	paused = false
	stealth_remaining = 0.0
	stealth_used = false
	creature_exposure.clear()
	creature_escaped.clear()
	light_slowdown.clear()
	for index in range(creatures.size()):
		creature_exposure.append(0.0)
		creature_escaped.append(false)
		creatures[index].reset_to_spawn()
		creatures[index].reset_round_audio()
		creatures[index].set_stealthed(false)
		light_slowdown.append(0.0)
	_sync_effect_visuals()
	beacon.reset_aim(world)
	result_label.text = ""
	_update_hud()
	_update_camera(0.0)

func _assign_opening_routes() -> void:
	_ai_routes.resize(creatures.size())
	_ai_routes.fill(Vector2i(-1, -1))
	_ai_route_uses.clear()
	var ai_indices: Array[int] = []
	for index in range(creatures.size()):
		if not _is_creature_controlled(index):
			ai_indices.append(index)
	ai_indices.shuffle()
	for approach in range(ai_indices.size()):
		var index := ai_indices[approach]
		_assign_ai_route(index, approach)
		_last_opening_variants[approach] = _ai_routes[index].y

func _assign_ai_route(index: int, opening_approach := -1) -> void:
	var previous_route := _ai_routes[index]
	var fewest_uses := -1
	var candidates: Array[Vector2i] = []
	for approach in range(LevelData.CREATURE_APPROACHES.size()):
		if approach == previous_route.x or (opening_approach >= 0 and approach != opening_approach):
			continue
		for variant in range(LevelData.CREATURE_APPROACHES[approach].size()):
			var route := Vector2i(approach, variant)
			if _ai_routes.has(route) or (opening_approach >= 0 and variant == _last_opening_variants.get(approach, -1)):
				continue
			var uses: int = _ai_route_uses.get(route, 0)
			if fewest_uses < 0 or uses < fewest_uses:
				candidates.clear()
				fewest_uses = uses
			if uses == fewest_uses:
				candidates.append(route)
	var chosen: Vector2i = candidates.pick_random()
	_ai_routes[index] = chosen
	_ai_route_uses[chosen] = fewest_uses + 1

	var waypoints := PackedVector3Array()
	var spawn := world.animal_spawn.global_position
	var goal := world.farm_goal.global_position
	goal.y = world.global_position.y
	var mirrored := spawn.z > goal.z
	var reference_spawn := LevelData.CREATURE_SPAWN
	var reference_goal := LevelData.FARM_GOAL
	if mirrored:
		reference_spawn.z *= -1.0
		reference_goal.z *= -1.0
	for point: Vector2 in LevelData.CREATURE_APPROACHES[chosen.x][chosen.y]:
		var offset := Vector2(randf_range(-0.45, 0.45), randf_range(-0.45, 0.45))
		var progress := clampf(inverse_lerp(reference_spawn.x, reference_goal.x, point.x), 0.0, 1.0)
		var shift := (spawn - reference_spawn).lerp(goal - reference_goal, progress)
		var z := (-point.y if mirrored else point.y) + shift.z + offset.y
		waypoints.append(world.constrain_creature(Vector3(point.x + shift.x + offset.x, goal.y, z)))
	var approach_direction := (waypoints[-1] - goal).normalized().rotated(Vector3.UP, randf_range(-0.35, 0.35))
	waypoints.append(goal + approach_direction * 1.6)
	creatures[index].set_ai_route(waypoints)

func _update_round(delta: float) -> void:
	var level: Dictionary = LEVELS[current_level]
	var input := _movement_input()
	var view_direction := role_camera.movement_direction(input)
	var online_round := online.in_round
	if (online.slots[0] != 0 if online_round else role == "beacon"):
		var light_direction := online.direction_for(0) if online_round else view_direction
		beacon.move_aim(light_direction, LevelData.LIGHT_MOVE_SPEED * delta, world)
	else:
		beacon.patrol(elapsed, LevelData.LIGHT_MOVE_SPEED * delta, world)

	for index in range(creatures.size()):
		var animal := creatures[index]
		if creature_escaped[index]:
			animal.animate_idle(delta)
			continue
		var player_controlled := _is_creature_controlled(index)
		if _respawn_at[index] > 0.0:
			if elapsed >= _respawn_at[index]:
				_respawn_at[index] = 0.0
				animal.return_to_spawn()
				animal.show()
				if not player_controlled:
					_assign_ai_route(index)
			continue
		var previous := animal.global_position
		var lit := beacon.is_creature_lit(animal, world)
		_update_light_slowdown(index, lit, delta)
		if player_controlled:
			var direction := online.direction_for(index + 1) if online_round else view_direction
			var energy := _online_stamina[index] if online_round else stamina
			if direction.is_zero_approx():
				energy = minf(1.0, energy + delta * 0.28)
			else:
				animal.move_with_direction(direction, delta, _creature_speed(level, index, energy) * direction.length())
				energy = maxf(0.0, energy - delta * (0.18 + float(level["heat"]) * 0.16))
			if online_round:
				_online_stamina[index] = energy
			else:
				stamina = energy
			lit = beacon.is_creature_lit(animal, world)
		else:
			var speed := 2.45 * float(level["speed"]) * _creature_species_speed(index)
			var light_multiplier := _light_speed_multiplier(index) if _has_effect(BEACON_EFFECT) else -1.0
			animal.move_autonomously(delta, elapsed, speed, lit, world, light_multiplier)
			lit = beacon.is_creature_lit(animal, world)
		animal.animate_motion(delta, previous, elapsed)

		if lit:
			creature_exposure[index] = minf(1.0, creature_exposure[index] + delta * 0.72)
			combo += delta
			if not online_round and role == "beacon":
				score += int(delta * (10.0 + minf(combo, 5.0) * 2.0))
			elif not online_round and index == 0:
				score = maxi(0, score - int(delta * 4.0))
		else:
			creature_exposure[index] = maxf(0.0, creature_exposure[index] - delta * 0.36)
			combo = maxf(0.0, combo - delta * 0.5)

		if creature_exposure[index] >= 1.0:
			creature_exposure[index] = 0.0
			_play_event_sound(GAME_FEEDBACK_SOUND)
			if index == 0 and stealth_remaining > 0.0:
				_stop_creature_stealth()
			animal.round_sound.stop()
			animal.hide()
			light_slowdown[index] = 0.0
			var delay := float(RESPAWN_DELAYS[mini(_captures[index], RESPAWN_DELAYS.size() - 1)])
			_captures[index] += 1
			_respawn_at[index] = elapsed + delay
			if online_round:
				_set_online_message("%s 被抓到，正在等待复活。", _species_for_creature(index))
			elif role == "beacon":
				score += 35
				_round_coins += 3
				result_label.text = tr("%s 被抓到！ +35 分 +3 金币") % tr(LevelData.SPECIES[_species_for_creature(index)]["name"])
			elif index == 0:
				score = maxi(0, score - 25)
				result_label.text = tr("你被抓到了！-25 分")
			continue

		if world.has_reached_farm(animal.global_position):
			creature_escaped[index] = true
			animal.round_sound.stop()
			creature_exposure[index] = 0.0
			if online_round:
				_set_online_message("%s 抵达农田！", _species_for_creature(index))
			elif role == "creature" and index == 0:
				_escape_time = elapsed
				score += 120 + int(time_left)
				result_label.text = tr("%s 成功抵达农田！") % tr(LevelData.SPECIES[_species_for_creature(index)]["name"])

func _update_round_outcome() -> void:
	var arrived := creature_escaped.count(true)
	var total := creatures.size()
	if arrived == total:
		_end_round(RoundOutcome.CREATURE_WIN)
	elif time_left <= 0.0:
		if arrived * 2 == total:
			_end_round(RoundOutcome.DRAW)
		elif arrived * 2 > total:
			_end_round(RoundOutcome.CREATURE_WIN)
		else:
			_end_round(RoundOutcome.BEACON_WIN)
	else:
		var awaiting_respawn := 0
		for deadline in _respawn_at:
			if deadline > 0.0:
				awaiting_respawn += 1
		if arrived + awaiting_respawn == total:
			_end_round(RoundOutcome.BEACON_WIN)

func _end_round(outcome: RoundOutcome) -> void:
	if online.in_round:
		online.end_round(outcome, _capture_online_state())
	else:
		_finish_round(outcome)

func _did_local_side_win(outcome: int) -> bool:
	var winning_outcome := RoundOutcome.BEACON_WIN if role == "beacon" else RoundOutcome.CREATURE_WIN
	return outcome == winning_outcome

func _total_captures() -> int:
	var total := 0
	for count in _captures:
		total += count
	return total

func _is_creature_controlled(index: int) -> bool:
	return online.slots[index + 1] != 0 if online.in_round else role == "creature" and index == 0

func _movement_input() -> Vector2:
	if control_mode == ControlMode.TOUCH:
		return touch_controls.movement
	if control_mode == ControlMode.GAMEPAD:
		for joypad in Input.get_connected_joypads():
			var stick := _gamepad_stick(joypad, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
			var horizontal := int(Input.is_joy_button_pressed(joypad, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(joypad, JOY_BUTTON_DPAD_LEFT))
			var vertical := int(Input.is_joy_button_pressed(joypad, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(joypad, JOY_BUTTON_DPAD_UP))
			var dpad := Vector2(horizontal, vertical)
			if not dpad.is_zero_approx():
				return dpad.normalized()
			if not stick.is_zero_approx():
				return stick
		return Vector2.ZERO
	var left := Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right := Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var forward := Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var back := Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	return Vector2(int(right) - int(left), int(back) - int(forward)).normalized()

func _creature_speed(level: Dictionary, index: int, energy: float) -> float:
	var stamina_factor := 0.52 + energy * 0.48
	var species: Dictionary = LevelData.SPECIES[_species_for_creature(index)]
	var style_speed := 1.0
	match species["movement"]:
		"dash":
			style_speed = 1.22 if fposmod(elapsed, 2.4) < 0.55 else 0.72
		"dart":
			style_speed = 0.86
		"glide":
			style_speed = 1.08
		"charge":
			style_speed = 1.28
		"formation":
			style_speed = 1.12
		"peck":
			style_speed = 0.9
	return 3.6 * float(level["speed"]) * stamina_factor * float(species["speed"]) * style_speed

func _creature_species_speed(index: int) -> float:
	return float(LevelData.SPECIES[_species_for_creature(index)]["speed"])

func _update_light_slowdown(index: int, lit: bool, delta: float) -> void:
	if index >= light_slowdown.size():
		return
	if _has_effect(BEACON_EFFECT) and lit:
		light_slowdown[index] = minf(1.0, light_slowdown[index] + delta / 1.25)
	else:
		light_slowdown[index] = maxf(0.0, light_slowdown[index] - delta * 0.7)

func _light_speed_multiplier(index: int) -> float:
	if index >= light_slowdown.size():
		return 1.0
	return lerpf(1.0, 0.2, light_slowdown[index])

func _update_ability_timers(delta: float) -> void:
	if stealth_remaining > 0.0:
		stealth_remaining = maxf(0.0, stealth_remaining - delta)
		if stealth_remaining == 0.0:
			_stop_creature_stealth()

func _setup_squad() -> void:
	for index in range(creatures.size()):
		var animal := creatures[index]
		animal.spawn_index = index
		animal.set_kind(_species_for_creature(index))
	_apply_colors()

func _squad_body_color(index: int) -> Color:
	var palette: int = _appearance["creature_palette"]
	if role == "creature" and index == 0:
		return _creature_body_color(creature_kind)
	return SQUAD_PALETTES[palette % SQUAD_PALETTES.size()][index]

func _creature_body_color(species_index: int) -> Color:
	var palette: int = _appearance["creature_palette"]
	if palette == SQUAD_PALETTES.size():
		return _appearance["creature_custom_color"]
	if palette == 0:
		return LevelData.SPECIES[species_index]["body"]
	return SQUAD_PALETTES[palette][0]

func _species_for_creature(index: int) -> int:
	if online.in_round:
		return OnlineSession.SPECIES[index]
	return posmod(creature_kind + index * 2, LevelData.SPECIES.size())

func _apply_level_visuals() -> void:
	_preview_chapter(current_level)
	var level: Dictionary = LEVELS[current_level]
	game_level_label.text = "%02d  %s" % [current_level + 1, tr(level["title"])]

func _preview_chapter(index: int) -> void:
	var level: Dictionary = LEVELS[index]
	world.apply_level(index)
	var period := online.time_of_day if online.in_round else time_of_day
	if world.time_of_day != period:
		world.set_time_of_day(period)
	timeline.set_chapter(index)
	level_name_label.text = "%s  ·  %s" % [tr(level["title"]), tr(level["season"])]
	level_desc_label.text = "%s\n%s" % [tr(level["weather"]), tr(level["rule"])]

func _update_hud() -> void:
	score_label.text = tr("得分  %d") % score
	coins_label.text = tr("金币  %d") % (coins + _round_coins)
	timer_label.text = tr("时间  %02d") % int(ceil(time_left))
	map_balance_label.text = tr("%d 金币") % coins
	var level: Dictionary = LEVELS[current_level]
	condition_label.text = "%s · %s" % [tr(level["weather"]), tr(LevelData.DAY_PERIOD_NAMES[world.time_of_day])]
	var has_stealth := _has_effect(CREATURE_EFFECT)
	var can_stealth := _round_input_active() and has_stealth and not stealth_used and not creature_escaped[0] and _respawn_at[0] == 0.0
	touch_controls.set_stealth_available(has_stealth, can_stealth)
	if online.in_round and screen == "game":
		_update_online_hud()
		return
	if role == "beacon":
		game_role_label.text = tr("灯塔守场 · 4 种动物")
		hint_label.text = tr("WASD 或方向键移动光圈。蓝色出生圈扫不到，阴影里的生物不会被抓。")
		ability_label.visible = screen == "game" and equipped_effect == BEACON_EFFECT
		if ability_label.visible:
			var slow_percent := 0
			for slowdown in light_slowdown:
				slow_percent = maxi(slow_percent, roundi(slowdown * 80.0))
			ability_label.text = tr("迟缓光 · 减速 %d%%") % slow_percent
	else:
		game_role_label.text = tr("小队：%s") % _squad_names()
		hint_label.text = tr("WASD 或方向键移动领队。避开光圈，也可躲进障碍的阴影。")
		ability_label.visible = screen == "game" and equipped_effect == CREATURE_EFFECT
		if ability_label.visible:
			if stealth_remaining > 0.0:
				ability_label.text = tr("隐匿 %.1f 秒") % stealth_remaining
			elif stealth_used:
				ability_label.text = tr("本局已使用隐匿")
			else:
				ability_label.text = tr(STEALTH_READY_HINTS[control_mode])
			hint_label.text += tr(STEALTH_ACTION_HINTS[control_mode])
		if float(level["heat"]) > 0.0:
			hint_label.text += tr("  当前章节有积热，停下可以恢复体力。")
	match control_mode:
		ControlMode.KEYBOARD:
			hint_label.text += tr(" %s视角。Esc 暂停。") % _mouse_camera_instruction()
			hint_label.text += tr(" 按 Enter 收起提示。")
		ControlMode.GAMEPAD:
			hint_label.text = (tr("左摇杆移动，右摇杆转动视角，Start 暂停。按 B 收起提示。")
				+ (tr(STEALTH_ACTION_HINTS[control_mode]) if has_stealth else ""))
		ControlMode.TOUCH:
			hint_label.text = (tr("左下摇杆移动，滑动画面转动视角。")
				+ (tr(STEALTH_ACTION_HINTS[control_mode]) if has_stealth else ""))
	pause_button.text = tr("暂停")
	pause_button.visible = screen == "game" and not round_finished and not paused
	finish_button.hide()
	if role == "creature":
		_show_respawn_countdown(0)
	ability_panel.visible = ability_label.visible

func _show_respawn_countdown(index: int) -> void:
	if running and _respawn_at[index] > 0.0:
		ability_label.show()
		ability_label.text = tr("复活倒计时 %d 秒") % maxi(1, ceili(_respawn_at[index] - elapsed - 0.000001))

func _finish_round(outcome: RoundOutcome) -> void:
	if not running:
		return
	running = false
	_stop_round_audio()
	_sync_round_input()
	round_finished = true
	if stealth_remaining > 0.0:
		_stop_creature_stealth()
	_round_result = ROUND_OUTCOME_MESSAGES[outcome]
	_round_reward = _round_coins
	if _did_local_side_win(outcome):
		_round_reward += 20 + int(score / 8.0)
	_round_coins = 0
	if _round_reward > 0:
		_award_coins(_round_reward)
	result_label.text = ""
	_dismiss_round_tips()
	_update_hud()
	_update_round_results()
	round_results.show()
	_play_results_music(outcome)
	if control_mode == ControlMode.GAMEPAD:
		_focus_current_menu()

func _update_round_results() -> void:
	var creature_side := role == "creature"
	round_results.get_node("%Outcome").text = tr(_round_result)
	round_results.get_node("%FactionValue").text = tr("生物方") if creature_side else tr("灯塔方")
	round_results.get_node("%CharacterValue").text = tr(LevelData.SPECIES[creature_kind]["name"]) if creature_side else tr("灯塔")
	round_results.get_node("%PerformanceLabel").text = "逃脱时间" if creature_side else "抓捕次数"
	if creature_side:
		round_results.get_node("%PerformanceValue").text = tr("%.1f 秒") % _escape_time if _escape_time >= 0.0 else tr("未逃脱")
	else:
		round_results.get_node("%PerformanceValue").text = str(_total_captures())
	round_results.get_node("%EarnedValue").text = "+%d" % _round_reward
	round_results.get_node("%BalanceValue").text = "%d + %d = %d" % [coins - _round_reward, _round_reward, coins]

func _on_results_character_pressed() -> void:
	_selected_species = creature_kind
	_leave_round_results("character" if role == "creature" else "beacon_appearance")

func _leave_round_results(destination: String) -> void:
	if destination == "faction":
		faction_page.set_selected(role)
	_set_screen(destination)
	_reset_round()

func _on_start_pressed() -> void:
	if screen != "level" or _map_roulette != null:
		return
	if role == "creature" and not _owned_species.has(creature_kind):
		return
	role_camera.reset_orbit()
	_reset_round()
	_assign_opening_routes()
	_set_screen("game")
	running = true
	paused = false
	_start_round_audio()
	_play_event_sound(ROUND_START_SOUND)
	_sync_round_input()
	result_label.text = tr("开始！")
	_update_hud()

func _on_character_next_pressed() -> void:
	if not _owned_species.has(_selected_species):
		return
	creature_kind = _selected_species
	_setup_squad()
	_set_screen("level")

func _on_character_back_pressed() -> void:
	faction_page.set_selected("creature")
	_set_screen("faction")

func _on_beacon_appearance_back_pressed() -> void:
	faction_page.set_selected("beacon")
	_set_screen("faction")

func _on_level_back_pressed() -> void:
	_set_screen("character" if role == "creature" else "beacon_appearance")

func _on_finish_pressed() -> void:
	if online.in_round and online.is_host() and round_finished:
		online.return_to_room()

func _on_game_menu_pressed() -> void:
	if online.in_round:
		_confirm_leave_online_round()
	else:
		_on_pause_pressed()

func _mouse_camera_instruction() -> String:
	return tr("拖动鼠标以转动") if camera_input_mode == 0 else tr("按住左键拖动视角")

func _on_pause_pressed() -> void:
	if screen == "game" and not online.in_round and not round_finished:
		_set_solo_paused(not paused)

func _set_solo_paused(value: bool) -> void:
	paused = value
	running = not paused
	get_tree().paused = paused
	music_player.stream_paused = paused
	modal_backdrop.visible = paused or screen == "settings"
	pause_menu.visible = paused
	if paused:
		resume_button.grab_focus()
	_sync_round_input()
	_update_hud()

func _on_abandon_round_pressed() -> void:
	if paused:
		_set_screen("main")
		_reset_round()

func _confirm_leave_online_round() -> void:
	leave_online_dialog.dialog_text = tr("离开会关闭房间并结束本局。") if online.is_host() else tr("离开后，你的位置将由 AI 接管。")
	leave_online_dialog.popup_centered()

func _on_species_selected(species_index: int) -> void:
	_selected_species = species_index
	_refresh_character_page()
	_play_selection_sound()

func _start_round_audio() -> void:
	var quarter := current_level / TimelineScript.QUARTER_PARTS.size()
	_play_looping_music(QUARTER_MUSIC[quarter].pick_random())
	world.set_round_ambience(true)

func _play_results_music(outcome: int) -> void:
	var music: AudioStreamWAV = DEFEAT_MUSIC
	if outcome == RoundOutcome.DRAW:
		music = DRAW_MUSIC
	elif _did_local_side_win(outcome):
		music = VICTORY_MUSIC
	_play_looping_music(music)

func _play_looping_music(music: AudioStreamWAV) -> void:
	music.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music.loop_end = roundi(music.get_length() * music.mix_rate)
	music_player.stream = music
	music_player.play()

func _stop_round_audio() -> void:
	if screen == "game":
		music_player.stop()
	world.set_round_ambience(false)
	for animal in creatures:
		animal.round_sound.stop()

func _refresh_character_page() -> void:
	var color: Color = LevelData.SPECIES[_selected_species]["body"]
	var owned := _owned_species.has(_selected_species)
	var palette: int = _appearance["creature_palette"]
	if owned:
		color = _creature_body_color(_selected_species)
	character_panel.show_species(
		_selected_species,
		_owned_species,
		coins,
		CREATURE_UNLOCK_PRICE,
		color,
		mini(palette, SQUAD_PALETTES.size() - 1),
		_unlocked_effects.has(CREATURE_EFFECT),
		equipped_effect == CREATURE_EFFECT,
		not equipped_effect.is_empty() and equipped_effect != CREATURE_EFFECT
	)
	character_panel.special_effect_button.tooltip_text = tr(EFFECT_DESCRIPTIONS[CREATURE_EFFECT])
	character_panel.show_custom_color(owned, coins, CUSTOM_COLOR_PRICE, _appearance["custom_colors_unlocked"], palette == SQUAD_PALETTES.size(), _appearance["creature_custom_color"])

func _squad_names() -> String:
	var names := PackedStringArray()
	for index in range(creatures.size()):
		names.append(tr(LevelData.SPECIES[_species_for_creature(index)]["name"]))
	return " / ".join(names)

func _on_chapter_selected(index: int) -> void:
	if _map_roulette != null:
		return
	current_level = index
	_fit_map_camera()
	map_camera.h_offset = 0.0
	_apply_level_visuals()

func _on_time_of_day_selected(period: int) -> void:
	time_of_day = period
	world.set_time_of_day(time_of_day)

func _on_special_effect_pressed(effect_id: String) -> void:
	var beacon_menu := screen == "level" and role == "beacon" and effect_id == BEACON_EFFECT
	var creature_menu := screen == "character" and role == "creature" and effect_id == CREATURE_EFFECT and _owned_species.has(_selected_species)
	if not (beacon_menu or creature_menu):
		return
	var new_balance := coins
	var next_unlocked := _unlocked_effects.duplicate()
	if not next_unlocked.has(effect_id):
		if coins < EFFECT_UNLOCK_PRICE:
			return
		new_balance -= EFFECT_UNLOCK_PRICE
		next_unlocked.append(effect_id)
	var next_equipped := "" if equipped_effect == effect_id else effect_id
	if _save_progress(new_balance, _owned_species, next_unlocked, next_equipped) != OK:
		if creature_menu:
			character_panel.notice.text = tr("无法写入存档，请重试。")
		else:
			beacon_effect_button.text = tr("存档失败 · 重试")
		return
	coins = new_balance
	_unlocked_effects = next_unlocked
	equipped_effect = next_equipped
	_sync_effect_visuals()
	_update_effect_selection()
	if screen == "character":
		_refresh_character_page()
	_update_hud()

func _update_effect_selection() -> void:
	var effect_unlocked := _unlocked_effects.has(BEACON_EFFECT)
	if not effect_unlocked:
		beacon_effect_button.text = tr("解锁迟缓光 · 100 金币") if coins >= EFFECT_UNLOCK_PRICE else tr("迟缓光还差 %d 金") % (EFFECT_UNLOCK_PRICE - coins)
	elif equipped_effect == BEACON_EFFECT:
		beacon_effect_button.text = tr("卸下迟缓光")
	else:
		beacon_effect_button.text = tr("替换为迟缓光") if not equipped_effect.is_empty() else tr("装备迟缓光")
	beacon_effect_button.disabled = _map_roulette != null or (not effect_unlocked and coins < EFFECT_UNLOCK_PRICE)
	beacon_effect_button.tooltip_text = tr(EFFECT_DESCRIPTIONS[BEACON_EFFECT])

func _has_effect(effect_id: String) -> bool:
	if online.in_round:
		return false
	var role_effect := BEACON_EFFECT if role == "beacon" else CREATURE_EFFECT
	return equipped_effect == effect_id and role_effect == effect_id

func _sync_effect_visuals() -> void:
	beacon.set_slow_effect(_has_effect(BEACON_EFFECT) and (screen == "game" or screen == "level"))
	beacon.set_fall_effect(_appearance["fall_effect"] if not online.in_round and role == "beacon" and screen == "game" else "")

func _activate_creature_stealth() -> void:
	if not _round_input_active() or stealth_used or not _has_effect(CREATURE_EFFECT) or creature_escaped[0] or _respawn_at[0] > 0.0:
		return
	stealth_used = true
	stealth_remaining = 3.0
	creatures[0].set_stealthed(true, true)
	_play_event_sound(GAME_FEEDBACK_SOUND)
	_update_hud()

func _stop_creature_stealth() -> void:
	stealth_remaining = 0.0
	if not creatures.is_empty():
		creatures[0].set_stealthed(false)

func _on_random_map_pressed() -> void:
	if screen != "level" or _map_roulette != null:
		return
	var winner := randi_range(0, LEVELS.size() - 1)
	var previews: Array[int] = []
	for index in range(LEVELS.size()):
		if index != winner and index != current_level:
			previews.append(index)
	previews.shuffle()
	_roulette_order.assign([current_level] + previews.slice(0, 6) + [winner])
	timeline.interactive = false
	random_map_button.disabled = true
	random_map_button.text = tr("抽选中…")
	level_start_button.disabled = true
	_roulette_chapter = current_level
	selection_sound_player.stop()

	_scroll_map_roulette(0.0)
	roulette_blur.visible = true
	_map_roulette = create_tween()
	_update_effect_selection()
	_map_roulette.tween_method(_scroll_map_roulette, 0.0, 1.0, ROULETTE_DURATION)
	_map_roulette.tween_interval(0.48 / ROULETTE_SPEED)
	_map_roulette.tween_callback(_finish_map_roulette.bind(winner))

func _scroll_map_roulette(time_fraction: float) -> void:
	var progress := (1.0 - pow(1.0 - time_fraction, 2.0)) * (_roulette_order.size() - 1)
	var step := mini(floori(progress + 0.5), _roulette_order.size() - 1)
	var index := _roulette_order[step]
	if index != _roulette_chapter:
		_roulette_chapter = index
		_preview_chapter(index)
		_play_event_sound(ROULETTE_CENTER_SOUND)
	var phase := clampf(absf(progress - float(step)) * 2.0, 0.0, 1.0)
	_fit_map_camera(lerpf(ROULETTE_CENTER_SCALE, 1.06, smoothstep(0.0, 1.0, phase)))
	var speed := 2.0 * (1.0 - time_fraction) * (_roulette_order.size() - 1) / ROULETTE_DURATION
	roulette_blur_material.set_shader_parameter("blur_amount", smoothstep(0.85, 3.25, speed) * 8.0)
	var viewport := get_viewport().get_visible_rect().size
	var width := map_camera.size * viewport.x / maxf(viewport.y, 1.0)
	var map_width := (world.farm_ground.mesh as PlaneMesh).size.x
	map_camera.h_offset = (progress - step) * (width + map_width + 4.0)

func _finish_map_roulette(winner: int) -> void:
	current_level = winner
	_end_map_roulette(true)

func _end_map_roulette(keep_closeup := false) -> void:
	_map_roulette = null
	_roulette_chapter = -1
	_roulette_order.clear()
	roulette_blur_material.set_shader_parameter("blur_amount", 0.0)
	roulette_blur.visible = false
	map_camera.h_offset = 0.0
	_fit_map_camera(ROULETTE_CENTER_SCALE if keep_closeup else 1.0)
	_apply_level_visuals()
	timeline.interactive = true
	random_map_button.disabled = false
	random_map_button.text = tr("随机选图")
	level_start_button.disabled = false
	_update_effect_selection()

func _on_cosmetic_pressed() -> void:
	var palette: int = _appearance["creature_palette"]
	var next_palette := 0 if palette == SQUAD_PALETTES.size() else (palette + 1) % SQUAD_PALETTES.size()
	_save_appearance({"creature_palette": next_palette})

func _on_beacon_palette_selected(index: int) -> void:
	_save_appearance({"beacon_palette": index})

func _on_fall_effect_selected(effect: String) -> void:
	beacon_appearance.preview_effect = effect
	if effect.is_empty() or _appearance["unlocked_fall_effects"].has(effect):
		_save_appearance({"fall_effect": effect})
	else:
		beacon_appearance.notice.text = tr("预览中 · 解锁后可在对局中使用")
		_refresh_beacon_appearance()

func _on_fall_effect_unlock_requested() -> void:
	var effect := beacon_appearance.preview_effect
	var unlocked: Array = _appearance["unlocked_fall_effects"].duplicate()
	if effect.is_empty() or unlocked.has(effect) or coins < FALL_EFFECT_PRICE:
		return
	unlocked.append(effect)
	_save_appearance({"unlocked_fall_effects": unlocked, "fall_effect": effect}, FALL_EFFECT_PRICE)

func _on_creature_custom_requested() -> void:
	if not _owned_species.has(_selected_species):
		return
	if _appearance["custom_colors_unlocked"]:
		_save_appearance({"creature_palette": SQUAD_PALETTES.size()})
	else:
		_unlock_custom_colors(false)

func _unlock_custom_colors(for_beacon: bool) -> void:
	if _appearance["custom_colors_unlocked"] or coins < CUSTOM_COLOR_PRICE:
		return
	var key := "beacon_palette" if for_beacon else "creature_palette"
	var index := BEACON_PALETTES.size() if for_beacon else SQUAD_PALETTES.size()
	_save_appearance({"custom_colors_unlocked": true, key: index}, CUSTOM_COLOR_PRICE)

func _preview_beacon_custom_color(color: Color) -> void:
	beacon_appearance.preview.set_appearance(color.darkened(0.46), color, beacon_appearance.preview_effect)

func _preview_creature_custom_color(color: Color) -> void:
	character_panel.preview.set_species(_selected_species, color)

func _commit_beacon_custom_color(color: Color) -> void:
	if color != _appearance["beacon_custom_color"]:
		_save_appearance({"beacon_custom_color": Color(color, 1.0)})

func _commit_creature_custom_color(color: Color) -> void:
	if color != _appearance["creature_custom_color"]:
		_save_appearance({"creature_custom_color": Color(color, 1.0)})

func _beacon_palette() -> Array:
	var palette: int = _appearance["beacon_palette"]
	if palette == BEACON_PALETTES.size():
		var color: Color = _appearance["beacon_custom_color"]
		return [color.darkened(0.46), color]
	return BEACON_PALETTES[palette]

func _refresh_beacon_appearance() -> void:
	var colors := _beacon_palette()
	beacon_appearance.refresh(_appearance["beacon_palette"], _appearance["unlocked_fall_effects"], coins, FALL_EFFECT_PRICE, CUSTOM_COLOR_PRICE, _appearance["custom_colors_unlocked"], _appearance["beacon_custom_color"])
	beacon_appearance.preview.set_appearance(colors[0], colors[1], beacon_appearance.preview_effect)

func _apply_colors() -> void:
	for index in range(creatures.size()):
		var species: Dictionary = LevelData.SPECIES[_species_for_creature(index)]
		creatures[index].apply_colors(species["body"] if online.in_round else _squad_body_color(index), species["accent"])
	var colors := _beacon_palette() if role == "beacon" and not online.in_round else BEACON_PALETTES[0]
	beacon.apply_colors(colors[0], colors[1])

func _save_appearance(changes: Dictionary, price := 0) -> void:
	var next := _appearance.duplicate()
	next.merge(changes, true)
	var balance := coins - price
	var error := _save_progress(balance, _owned_species, _unlocked_effects, equipped_effect, next)
	if error == OK:
		_appearance = next
		coins = balance
	_apply_colors()
	if screen == "beacon_appearance":
		_refresh_beacon_appearance()
		beacon_appearance.notice.text = tr("无法写入存档，请重试。") if error != OK else ""
	elif screen == "character":
		_refresh_character_page()
		if error != OK:
			character_panel.notice.text = tr("无法写入存档，请重试。")

func _on_unlock_requested() -> void:
	if screen != "character" or _owned_species.has(_selected_species) or coins < CREATURE_UNLOCK_PRICE:
		return
	var owned := _owned_species.duplicate()
	owned.append(_selected_species)
	var balance := coins - CREATURE_UNLOCK_PRICE
	if _save_progress(balance, owned, _unlocked_effects, equipped_effect) != OK:
		character_panel.notice.text = tr("无法写入存档，请重试。")
		return
	_owned_species = owned
	coins = balance
	_refresh_character_page()

func _load_progress() -> void:
	var progress := ConfigFile.new()
	if progress.load(PROGRESS_PATH) != OK:
		return
	var balance: Variant = progress.get_value("player", "coins", coins)
	if balance is int and balance >= 0:
		coins = balance
	var owned: Variant = progress.get_value("player", "unlocked_species", [])
	if owned is Array:
		for species_index: Variant in owned:
			if species_index is int and species_index >= 0 and species_index < LevelData.SPECIES.size() and not _owned_species.has(species_index):
				_owned_species.append(species_index)
	var unlocked: Variant = progress.get_value("player", "unlocked_effects", [])
	if unlocked is Array:
		for effect_id: Variant in unlocked:
			if effect_id is String and effect_id in [BEACON_EFFECT, CREATURE_EFFECT] and not _unlocked_effects.has(effect_id):
				_unlocked_effects.append(effect_id)
	var saved_effect: Variant = progress.get_value("player", "equipped_effect", "")
	if saved_effect is String and saved_effect in _unlocked_effects:
		equipped_effect = saved_effect
	var custom_unlocked: Variant = progress.get_value("appearance", "custom_colors_unlocked", false)
	_appearance["custom_colors_unlocked"] = custom_unlocked is bool and custom_unlocked
	for color_key in ["beacon_custom_color", "creature_custom_color"]:
		var color: Variant = progress.get_value("appearance", color_key, _appearance[color_key])
		if color is Color:
			_appearance[color_key] = Color(color, 1.0)
	for key in ["beacon_palette", "creature_palette"]:
		var value: Variant = progress.get_value("appearance", key, 0)
		var count := BEACON_PALETTES.size() if key == "beacon_palette" else SQUAD_PALETTES.size()
		var last := count if _appearance["custom_colors_unlocked"] else count - 1
		if value is int and value >= 0 and value <= last:
			_appearance[key] = value
	var unlocked_fall_effects: Variant = progress.get_value("appearance", "unlocked_fall_effects", [])
	if unlocked_fall_effects is Array:
		for effect: Variant in unlocked_fall_effects:
			if effect is String and not effect.is_empty() and BeaconAppearancePage.EFFECT_NAMES.has(effect) and not _appearance["unlocked_fall_effects"].has(effect):
				_appearance["unlocked_fall_effects"].append(effect)
	var fall_effect: Variant = progress.get_value("appearance", "fall_effect", "")
	if fall_effect in _appearance["unlocked_fall_effects"]:
		_appearance["fall_effect"] = fall_effect

func _save_progress(balance: int, owned: Array[int], unlocked_effects: Array[String], selected_effect: String, appearance: Dictionary = {}) -> Error:
	var progress := ConfigFile.new()
	progress.set_value("player", "coins", balance)
	progress.set_value("player", "unlocked_species", owned)
	progress.set_value("player", "unlocked_effects", unlocked_effects)
	progress.set_value("player", "equipped_effect", selected_effect)
	if appearance.is_empty():
		appearance = _appearance
	for key: String in appearance:
		progress.set_value("appearance", key, appearance[key])
	var pending_path := PROGRESS_PATH + ".tmp"
	var error := progress.save(pending_path)
	if error != OK:
		return error
	return DirAccess.rename_absolute(pending_path, PROGRESS_PATH)

func _award_coins(amount: int) -> void:
	coins += amount
	if _save_progress(coins, _owned_species, _unlocked_effects, equipped_effect) != OK:
		push_warning("Unable to save the coin balance.")

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		if _handle_gamepad_button(event.button_index):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and control_mode == ControlMode.KEYBOARD and _round_input_active():
		if camera_input_mode == 0 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			role_camera.orbit_mouse(event.screen_relative)
		elif camera_input_mode == 1 and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			role_camera.orbit_mouse(event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		match screen:
			"game":
				match event.keycode:
					KEY_ESCAPE:
						if online.in_round:
							_confirm_leave_online_round()
						elif settings_page.visible:
							if _settings_popup_visible():
								return
							_on_settings_back_pressed()
						else:
							_on_pause_pressed()
					KEY_E:
						if control_mode != ControlMode.KEYBOARD or paused:
							return
						_activate_creature_stealth()
					KEY_ENTER, KEY_KP_ENTER:
						if not running or leave_online_dialog.visible or not hint_label.visible:
							return
						_dismiss_round_tips()
					_: return
			"faction":
				match event.keycode:
					KEY_LEFT, KEY_A, KEY_KP_4: faction_page.set_selected("creature")
					KEY_RIGHT, KEY_D, KEY_KP_6: faction_page.set_selected("beacon")
					KEY_ENTER, KEY_KP_ENTER: faction_page.confirm_selection()
					KEY_ESCAPE: _on_faction_back_pressed()
					_: return
			"settings":
				if event.keycode != KEY_ESCAPE or _settings_popup_visible():
					return
				_on_settings_back_pressed()
			"online":
				if event.keycode != KEY_ESCAPE or room.slots.get_popup().visible or room.maps.get_popup().visible or room.time_options.get_popup().visible:
					return
				_leave_online_room()
			_: return
		get_viewport().set_input_as_handled()

func _handle_gamepad_button(button: JoyButton) -> bool:
	if screen == "game" and not settings_page.visible and not leave_online_dialog.visible:
		if control_mode != ControlMode.GAMEPAD:
			return false
		if round_finished:
			if online.in_round and (button == JOY_BUTTON_START or button == JOY_BUTTON_B):
				_confirm_leave_online_round()
				return true
			return false
		if button == JOY_BUTTON_START or (paused and button == JOY_BUTTON_B):
			_on_game_menu_pressed()
			return true
		if _round_input_active():
			match button:
				JOY_BUTTON_A: _activate_creature_stealth()
				JOY_BUTTON_B: _dismiss_round_tips()
				_: return false
			return true
		return false
	if settings_page.visible and button == JOY_BUTTON_B:
		if _settings_popup_visible():
			return false
		_on_settings_back_pressed()
		return true
	if screen == "mode":
		return mode_page.handle_gamepad_button(button)
	if screen == "faction":
		match button:
			JOY_BUTTON_DPAD_LEFT: faction_page.set_selected("creature")
			JOY_BUTTON_DPAD_RIGHT: faction_page.set_selected("beacon")
			JOY_BUTTON_A: faction_page.confirm_selection()
			JOY_BUTTON_B: _on_faction_back_pressed()
			_: return false
		return true
	if button == JOY_BUTTON_B:
		match screen:
			"character": _on_character_back_pressed()
			"beacon_appearance": _on_beacon_appearance_back_pressed()
			"level": _on_level_back_pressed()
			"online":
				if room.slots.get_popup().visible or room.maps.get_popup().visible or room.time_options.get_popup().visible:
					return false
				_leave_online_room()
			_: return false
		return true
	if get_viewport().gui_get_focus_owner() == null:
		_focus_current_menu()
		return get_viewport().gui_get_focus_owner() != null
	return false

func _settings_popup_visible() -> bool:
	return window_option.get_popup().visible or camera_option.get_popup().visible or language_option.get_popup().visible or control_option.get_popup().visible

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_online_focused = false
		if running and online.in_round:
			_sync_round_input()
		elif running:
			_on_pause_pressed()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_online_focused = true
		if running and online.in_round:
			_sync_round_input()

func _host_online_room() -> void:
	if not online.is_open() and online.host_room() != OK:
		room.status.text = tr("创建失败。请检查 UDP %d 是否被其他程序占用。") % OnlineSession.PORT

func _join_online_room() -> void:
	if online.is_open():
		return
	var address := room.address.text.strip_edges()
	if not OnlineSession.is_lan_address(address):
		room.status.text = tr("请输入房主显示的局域网 IPv4 地址。")
		return
	if online.join_room(address) != OK:
		room.status.text = tr("无法连接该地址。")

func _select_online_slot(slot: int) -> void:
	online.select_slot(slot)
	room.refresh(online)

func _toggle_online_ready() -> void:
	online.set_ready(not online.ready_peers.has(multiplayer.get_unique_id()))

func _refresh_online_room() -> void:
	if screen == "online":
		room.refresh(online)

func _leave_online_room() -> void:
	online.close_room()
	_clear_online_round()
	_set_screen("mode")

func _on_online_connection_lost(message: String) -> void:
	_clear_online_round()
	_set_screen("online")
	room.status.text = tr(message)

func _start_online_round(chapter: int) -> void:
	_solo_role = role
	_solo_chapter = current_level
	_online_slot = online.local_slot()
	role = "beacon" if _online_slot == 0 else "creature"
	current_level = chapter
	_online_clock = 0.0
	_online_snapshot.clear()
	_online_stamina.fill(1.0)
	role_camera.reset_orbit()
	_setup_squad()
	_apply_level_visuals()
	_reset_round()
	if online.is_host():
		_assign_opening_routes()
	_set_screen("game")
	running = true
	_start_round_audio()
	_set_online_message("开始！")
	_play_event_sound(ROUND_START_SOUND)
	_sync_round_input()

func _set_online_message(message: String, species := -1) -> void:
	_online_message = message
	_online_message_species = species
	var translated := tr(message)
	if species >= 0:
		translated = translated % tr(LevelData.SPECIES[species]["name"])
	result_label.text = translated

func _capture_online_state() -> Dictionary:
	var positions := PackedVector3Array()
	var headings := PackedFloat32Array()
	var escaped := PackedByteArray()
	for index in range(creatures.size()):
		var animal := creatures[index]
		positions.append(animal.global_position)
		headings.append(animal.rotation.y)
		escaped.append(int(creature_escaped[index]))
	return {
		"light": beacon.light_rig.global_position,
		"positions": positions,
		"headings": headings,
		"escaped": escaped,
		"captures": _captures.duplicate(),
		"respawn_at": _respawn_at.duplicate(),
		"elapsed": elapsed,
		"time_left": time_left,
		"message": _online_message,
		"message_species": _online_message_species,
	}

func _receive_online_snapshot(state: Dictionary) -> void:
	if not running:
		return
	_online_snapshot = state
	elapsed = state["elapsed"]
	time_left = state["time_left"]
	_set_online_message(state["message"], state.get("message_species", -1))
	var escaped: PackedByteArray = state["escaped"]
	var captures: PackedInt32Array = state["captures"]
	var respawn_at: PackedFloat64Array = state["respawn_at"]
	var positions: PackedVector3Array = state["positions"]
	for index in range(creatures.size()):
		var animal := creatures[index]
		if respawn_at[index] == 0.0 and (_respawn_at[index] > 0.0 or captures[index] != _captures[index]):
			animal.return_to_spawn()
			animal.global_position = positions[index]
		if respawn_at[index] > 0.0 or (escaped[index] and not creature_escaped[index]):
			animal.round_sound.stop()
		animal.visible = respawn_at[index] == 0.0
		creature_escaped[index] = escaped[index] != 0
	_respawn_at = respawn_at
	if captures != _captures:
		_play_event_sound(GAME_FEEDBACK_SOUND)
	_captures = captures
	_update_hud()

func _render_online_snapshot(delta: float, snap := false) -> void:
	if _online_snapshot.is_empty():
		return
	var blend := 1.0 if snap else 1.0 - exp(-delta * 20.0)
	beacon.set_aim(beacon.light_rig.global_position.lerp(_online_snapshot["light"], blend), world)
	var positions: PackedVector3Array = _online_snapshot["positions"]
	var headings: PackedFloat32Array = _online_snapshot["headings"]
	for index in range(creatures.size()):
		var animal := creatures[index]
		var previous := animal.global_position
		animal.global_position = previous.lerp(positions[index], blend)
		animal.rotation.y = lerp_angle(animal.rotation.y, headings[index], blend)
		if _respawn_at[index] > 0.0:
			continue
		if creature_escaped[index]:
			animal.animate_idle(delta)
		else:
			animal.animate_motion(delta, previous, elapsed)

func _finish_online_round(outcome: int, state: Dictionary) -> void:
	if not online.is_host():
		_receive_online_snapshot(state)
		_render_online_snapshot(0.0, true)
	running = false
	round_finished = true
	leave_online_dialog.hide()
	_stop_round_audio()
	_sync_round_input()
	result_label.text = tr(ROUND_OUTCOME_MESSAGES[outcome])
	_dismiss_round_tips()
	_update_hud()
	_play_results_music(outcome)
	if control_mode == ControlMode.GAMEPAD and finish_button.visible:
		finish_button.grab_focus()

func _return_to_online_room() -> void:
	_clear_online_round()
	_set_screen("online")

func _clear_online_round() -> void:
	if _online_slot < 0:
		return
	_online_slot = -1
	_online_snapshot.clear()
	running = false
	round_finished = false
	leave_online_dialog.hide()
	_stop_round_audio()
	role = _solo_role
	current_level = _solo_chapter
	_setup_squad()
	_apply_level_visuals()
	_reset_round()

func _on_online_slot_vacated(slot: int) -> void:
	if running and slot > 0 and not creature_escaped[slot - 1] and _respawn_at[slot - 1] == 0.0:
		_assign_ai_route(slot - 1)
	if running:
		_set_online_message("一位玩家已离开，AI 接管了该位置。")

func _update_online_hud() -> void:
	var escaped := creature_escaped.count(true)
	var title := tr("灯塔") if _online_slot == 0 else tr(LevelData.SPECIES[OnlineSession.SPECIES[_online_slot - 1]]["name"])
	game_role_label.text = tr("联机 · %s") % title
	score_label.text = tr("抓获 %d") % _total_captures()
	coins_label.text = tr("抵达 %d / %d") % [escaped, creatures.size()]
	var objective := tr("移动光圈，守住农田") if _online_slot == 0 else tr("避开光圈，和队友一起抵达农田")
	match control_mode:
		ControlMode.KEYBOARD:
			hint_label.text = tr("WASD 或方向键%s。%s视角。Esc 离开联机。") % [objective, _mouse_camera_instruction()]
			hint_label.text += tr(" 按 Enter 收起提示。")
		ControlMode.GAMEPAD:
			hint_label.text = tr("左摇杆移动，右摇杆转动视角，Start 离开联机。按 B 收起提示。")
		ControlMode.TOUCH:
			hint_label.text = tr("左下摇杆移动，滑动画面转动视角。")
	ability_label.hide()
	if _online_slot > 0:
		_show_respawn_countdown(_online_slot - 1)
	ability_panel.visible = ability_label.visible
	pause_button.text = tr("离开")
	finish_button.visible = round_finished and online.is_host()
	pause_button.visible = control_mode == ControlMode.TOUCH and not finish_button.visible
	finish_button.text = tr("返回房间")
