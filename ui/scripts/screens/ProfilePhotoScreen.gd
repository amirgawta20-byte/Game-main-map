extends PhoenixScreen

var _preview: TextureRect
var _status: Label
var _dialog: FileDialog
var _pending: PackedByteArray = PackedByteArray()
var _mime := "image/png"

func _build() -> void:
	var body := UiFactory.safe_page(self, "res://ui/assets/backgrounds/bg_compound.jpg", 0.7)
	body.add_child(UiFactory.header("PROFILE PHOTO", "profile"))
	body.add_child(UiFactory.muted("Choose an image, then send it. The account service stores it. This screen does not upload anywhere by itself.", 14))
	var row := UiFactory.hbox(16)
	UiFactory.expand(row)
	body.add_child(row)
	var frame := UiFactory.panel(true)
	frame.custom_minimum_size = Vector2(280, 280)
	row.add_child(frame)
	_preview = TextureRect.new()
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_preview.custom_minimum_size = Vector2(260, 260)
	frame.add_child(_preview)
	var actions := UiFactory.vbox(8)
	UiFactory.expand(actions)
	row.add_child(actions)
	var pick := UiFactory.button("CHOOSE IMAGE", "primary")
	pick.pressed.connect(_open_dialog)
	actions.add_child(pick)
	var apply := UiFactory.button("SEND PHOTO UPDATE", "default")
	apply.pressed.connect(_send)
	actions.add_child(apply)
	_status = UiFactory.muted("No file selected.", 14)
	actions.add_child(_status)
	_dialog = FileDialog.new()
	_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg ; Images"])
	_dialog.title = "Profile photo"
	_dialog.file_selected.connect(_on_file)
	add_child(_dialog)

func _open_dialog() -> void:
	_dialog.popup_centered_ratio(0.7)

func _on_file(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_status.text = "Could not read that file."
		return
	_pending = file.get_buffer(file.get_length())
	file.close()
	_mime = "image/jpeg" if path.to_lower().ends_with(".jpg") or path.to_lower().ends_with(".jpeg") else "image/png"
	var image := Image.new()
	var err := image.load(path)
	if err != OK:
		_status.text = "That file is not a readable image."
		_pending = PackedByteArray()
		return
	_preview.texture = ImageTexture.create_from_image(image)
	_status.text = "Unsent preview. Press send to request the update."

func _send() -> void:
	if _pending.is_empty():
		UIManager.notify("Choose an image first.", "error")
		return
	UIManager.request_profile_photo.emit(_pending, _mime)

func on_enter(_payload: Dictionary) -> void:
	watch_state()

func on_exit() -> void:
	stop_watch()

func refresh() -> void:
	if UIState.photo != null and _pending.is_empty():
		_preview.texture = UIState.photo
		_status.text = "Current profile photo."
