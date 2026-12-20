extends SceneTree
func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art"))
	preload("res://tools/figures.gd").new().bake()
	preload("res://tools/land.gd").new().bake()
	quit()
