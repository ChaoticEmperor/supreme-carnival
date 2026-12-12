class_name HordeViews
extends Node3D
## Holds the ways the horde can be drawn and shows one of them: the modular zombies
## drawn in batches (the default), the box zombies, or the modular zombies as one skeleton
## each (kept for measuring). A view is built the first time it is asked for.

enum Mode { BOX, MODULAR, SKELETONS }

var horde: HordeManager
var mode: Mode = Mode.MODULAR

var _views: Dictionary[Mode, Node3D] = {}


func setup(the_horde: HordeManager) -> void:
	horde = the_horde
	show_mode(Mode.MODULAR)


func show_mode(wanted: Mode) -> void:
	mode = wanted
	if not _views.has(wanted):
		var view: Node3D
		match wanted:
			Mode.MODULAR:
				view = ModularHordeView.new()
			Mode.SKELETONS:
				view = SkeletonHordeView.new()
			_:
				view = HordeView.new()
		view.name = String(Mode.keys()[wanted]).to_pascal_case()
		add_child(view)
		view.call(&"setup", horde)
		_views[wanted] = view
	for key: Mode in _views:
		_views[key].visible = key == wanted
		_views[key].set_physics_process(key == wanted)


func current() -> Node3D:
	return _views[mode]
