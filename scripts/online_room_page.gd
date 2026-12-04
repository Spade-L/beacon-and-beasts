extends Control

const Session := preload("res://scripts/online_session.gd")

@onready var address: LineEdit = %Address
@onready var host_button: Button = %Host
@onready var join_button: Button = %Join
@onready var status: Label = %Status
@onready var roster: Label = %Roster
@onready var slots: OptionButton = %Slot
@onready var maps: OptionButton = %Map
@onready var time_options: OptionButton = %Time
@onready var ready_button: Button = %Ready
@onready var start_button: Button = %Start
@onready var leave_button: Button = %Leave

func _ready() -> void:
	slots.add_item(tr("灯塔"))
	for species: int in Session.SPECIES:
		slots.add_item(LevelData.SPECIES[species]["name"])
	for level: Dictionary in LevelData.LEVELS:
		maps.add_item(level["title"])
	for label in LevelData.DAY_PERIOD_NAMES:
		time_options.add_item(label)

func refresh(session: Session) -> void:
	var local := session.local_slot()
	var joined := local >= 0
	var host := session.is_host()
	var local_id := session.multiplayer.get_unique_id()
	host_button.disabled = session.is_open()
	join_button.disabled = session.is_open()
	address.editable = not session.is_open()
	leave_button.text = tr("离开房间") if session.is_open() else tr("返回模式")
	slots.disabled = not joined
	maps.disabled = not host
	maps.select(session.chapter)
	time_options.disabled = not host
	time_options.select(session.time_of_day)
	ready_button.visible = joined and not host
	ready_button.text = tr("取消准备") if session.ready_peers.has(local_id) else tr("准备")
	start_button.visible = host
	start_button.disabled = not session.can_start()
	var rows := PackedStringArray()
	var players := 0
	for index in range(session.slots.size()):
		var peer_id := session.slots[index]
		slots.set_item_disabled(index, peer_id != 0 and index != local)
		var occupant := "AI"
		if peer_id > 0:
			players += 1
			occupant = tr("房主") if peer_id == Session.SERVER else (tr("已准备") if session.ready_peers.has(peer_id) else tr("未准备"))
			if index == local:
				occupant += tr(" · 你")
		rows.append("%s    %s" % [tr(slots.get_item_text(index)), occupant])
	roster.text = tr("%d / 5 人\n%s") % [players, "\n".join(rows)] if joined else tr("灯塔与四只生物均可由玩家接管。")
	slots.select(local)
	if session.connecting:
		status.text = tr("正在连接…")
	elif host:
		var local_addresses := IP.get_local_addresses()
		var addresses := PackedStringArray()
		for item in local_addresses:
			if Session.is_lan_address(item) and not item.begins_with("127."):
				addresses.append(item)
		status.text = tr("房间地址  %s   ·   UDP %d") % [" / ".join(addresses) if not addresses.is_empty() else "127.0.0.1", Session.PORT]
	elif joined:
		status.text = tr("已加入房间 · 选择位置后点击准备")
	else:
		status.text = tr("同一台电脑可输入 127.0.0.1，局域网请填房主显示的 IP。")
