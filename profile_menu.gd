class_name ProfileMenu
extends Control

signal profile_changed

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	%CreateButton.pressed.connect(_on_create)
	%NameEdit.text_submitted.connect(func(_t): _on_create())
	%DeleteButton.pressed.connect(_on_delete_pressed)
	%DeleteConfirm.confirmed.connect(_on_delete_confirmed)
	visibility_changed.connect(func(): if visible: _rebuild())
	_rebuild()

func _rebuild() -> void:
	for c in %ProfileList.get_children(): 
		c.queue_free()
	for n in Profiles.names():
		var b := Button.new()
		b.text = ("> " if n == Profiles.current else "") + n
		b.pressed.connect(_select.bind(n))
		%ProfileList.add_child(b)
	%DeleteButton.disabled = Profiles.is_debug()

func _select(profile_name: String) -> void:
	Profiles.select(profile_name)
	_rebuild()
	profile_changed.emit()

func _on_create() -> void:
	if Profiles.create(%NameEdit.text):
		%NameEdit.clear()
		_rebuild()
		profile_changed.emit()

func _on_delete_pressed() -> void:
	%DeleteConfirm.dialog_text = 'Delete "%s" and all its progress?' % Profiles.current
	%DeleteConfirm.popup_centered()

func _on_delete_confirmed() -> void:
	Profiles.delete(Profiles.current)
	_rebuild()
	profile_changed.emit()
