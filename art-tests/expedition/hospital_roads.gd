extends TileMapLayer
## 16 connection masks x 64 continuous world phases. Ground decoration only.
const META=preload("res://expedition/art/hospital/roads-v2/manifest.json")
const ROAD=preload("res://expedition/art/hospital/roads-v2/road-atlas.png")
const PAVING=preload("res://expedition/art/hospital/roads-v2/paving-atlas.png")
const OVERLAYS=preload("res://expedition/art/hospital/roads-v2/overlays.png")
var cells: Dictionary={}
var paving_layer: TileMapLayer
var overlay_layer: Node2D

func atlas_set(texture: Texture2D,columns: int,rows: int) -> TileSet:
	var tiles:=TileSet.new();tiles.tile_size=Vector2i(48,48)
	var source:=TileSetAtlasSource.new();source.texture=texture;source.texture_region_size=Vector2i(48,48)
	for y in range(rows):
		for x in range(columns):source.create_tile(Vector2i(x,y))
	tiles.add_source(source,0);return tiles

func _ready() -> void:
	# Parent scale .5 converts 48-source-pixel tiles into the original world24 cells.
	scale=Vector2.ONE;position=Vector2(-24,-24);z_index=1
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	collision_enabled=false;navigation_enabled=false
	tile_set=atlas_set(ROAD,16,64)
	var candidates: Dictionary={}
	for cell in cells:
		if cells[cell] not in [1,2]:continue
		for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:candidates[cell+offset]=true
	for cell in candidates:
		var bits:=0
		var offsets=[Vector2i(-1,-1),Vector2i(0,-1),Vector2i(-1,0),Vector2i.ZERO]
		for i in range(4):
			if cells.get(cell+offsets[i],-1) in [1,2]:bits|=1<<i
		var phase:=posmod(int(cell.x),8)+posmod(int(cell.y),8)*8
		set_cell(cell,0,Vector2i(bits,phase))
	paving_layer=TileMapLayer.new();paving_layer.name="Paving"
	paving_layer.position=Vector2(24,24);paving_layer.z_index=1
	paving_layer.tile_set=atlas_set(PAVING,8,8)
	paving_layer.collision_enabled=false;paving_layer.navigation_enabled=false
	add_child(paving_layer)
	for cell in cells:
		if cells[cell]==2:paving_layer.set_cell(cell,0,Vector2i(posmod(int(cell.x),8),posmod(int(cell.y),8)))
	overlay_layer=Node2D.new();overlay_layer.name="WearOverlays"
	overlay_layer.position=Vector2(24,24);overlay_layer.z_index=2
	overlay_layer.draw.connect(func():paint_overlays(overlay_layer));add_child(overlay_layer)

func paint_overlays(node: Node2D) -> void:
	for entry in META.data.overlays:
		var p:=Vector2(entry.center[0],entry.center[1])
		# Stale decoration can never spill into a changed hospital room or lawn.
		var cell:=Vector2i(floori(p.x/24),floori(p.y/24));var clear:=true
		for dy in range(-2,3):
			for dx in range(-2,3):
				if cells.get(cell+Vector2i(dx,dy),-1)!=1:clear=false
		if not clear:continue
		node.draw_texture_rect_region(OVERLAYS,Rect2(p*2-Vector2(48,48),Vector2(96,96)),Rect2(entry.variant*96,entry.kind*96,96,96))
