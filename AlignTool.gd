extends SceneTree

func _init():
	print("--- ALIGN TOOL START ---")
	var files = ["fazenda", "floresta", "lenhador", "mina", "tenda", "lago"]
	for f in files:
		var tres_path = "res://Data/%s.tres" % f
		var card = load(tres_path)
		if not card or not card.texture:
			print("Failed to load " + f)
			continue
		
		var img = card.texture.get_image()
		if not img:
			print("Failed to get image for " + f)
			continue
			
		var rect = img.get_used_rect()
		print("File: %s | Full Size: %s | Used Rect: %s" % [f, img.get_size(), rect])
	
	print("--- ALIGN TOOL END ---")
	quit()
