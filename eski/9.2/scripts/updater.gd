class_name Updater
extends CanvasLayer
signal closed
var _panel: AcceptDialog
func _ready() -> void:
	layer = 20
	_panel = AcceptDialog.new()
	_panel.title = "F-SPEED Test"
	_panel.dialog_text = "9.2.0   /   41 araç   /   6 pist\nÇevrim içi yarışlar 2–4 oyuncu içindir.\nYarış sırasında kurucu odada kalmalıdır."
	_panel.ok_button_text = "KAPAT"
	_panel.visibility_changed.connect(func():
		if not _panel.visible:
			closed.emit())
	add_child(_panel)
func check_manual() -> void:
	if OS.get_name() == "Android" and Engine.has_singleton("FSpeedUpdater"):
		Engine.get_singleton("FSpeedUpdater").check()
		return
	_panel.popup_centered(Vector2i(520, 180))
