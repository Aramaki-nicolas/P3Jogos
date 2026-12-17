@tool
extends EditorScript

func _run() -> void:
	var root: Node = EditorInterface.get_edited_scene_root()
	if root == null:
		push_error("Abra a cena primeiro")
		return
	print("Cena: ", root.name, " | nós: ", _count(root))
	_scan(root, root)
	print("Scan terminado")

func _count(n: Node) -> int:
	var c: int = 1
	for ch: Node in n.get_children():
		c += _count(ch)
	return c

func _scan(n: Node, root: Node) -> void:
	for p: Dictionary in n.get_property_list():
		if p["type"] == TYPE_OBJECT and (p["usage"] & PROPERTY_USAGE_STORAGE) != 0:
			var r: Variant = n.get(p["name"])
			if r is Resource:
				var res: Resource = r
				if res.resource_path == "" or res.resource_path.contains("::"):
					if res is Mesh or res is Shape3D or res is Texture2D:
						print("%s | %s.%s | %s" % [root.get_path_to(n), n.get_class(), p["name"], res.get_class()])
	for ch: Node in n.get_children():
		_scan(ch, root)
