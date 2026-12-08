extends Node
## Charge (compile) tous les scripts du jeu avec les autoloads présents.
func _ready():
	var bad := 0
	for f in _list("res://scripts"):
		var s = load(f)
		if s == null or not (s as GDScript).can_instantiate():
			print("ECHEC : ", f)
			bad += 1
	print("COMPILE_CHECK fichiers en erreur : ", bad)
	get_tree().quit(1 if bad > 0 else 0)

func _list(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out += _list(dir + "/" + d)
	return out
