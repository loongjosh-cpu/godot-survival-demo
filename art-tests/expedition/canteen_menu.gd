extends RefCounted
const Canteen=preload("res://expedition/canteen.gd")
static func details(ui) -> void:
	var grid=ui.arena.bag if ui.selected_source=="bag" else ui.arena.current_grid()
	if grid==null or ui.selected<0 or ui.selected>=grid.entries.size() or grid.entries[ui.selected].id!="canteen":return
	var entry: Dictionary=grid.entries[ui.selected];var amount:=Canteen.State.servings(entry)
	ui.detail_note("净水 %d / %d份" % [amount,Canteen.State.capacity()],Vector2(0,44)).size.y=14
	if ui.selected_source!="bag":ui.detail_note("取至背包后使用",Vector2(0,66)).size.y=40;return
	var index: int=ui.selected;var expected: Dictionary=entry.duplicate(true)
	var drink=ui.button("饮用",Rect2(0,60,76,22),func():Canteen.apply(ui.arena,index,"drink",false,expected),ui.details)
	drink.name="CanteenDrink"
	drink.disabled=amount==0 or ui.arena.survival.water>=100
	ui.detail_note("补充净水1份",Vector2(0,86)).size.y=12
	var fill=ui.button("背包",Rect2(0,100,36,22),func():Canteen.apply(ui.arena,index,"fill",false,expected),ui.details)
	fill.name="CanteenFillBag"
	fill.disabled=amount>=Canteen.State.capacity() or ui.arena.bag.count("water")==0
	var external: bool=ui.arena.accessible_store() and ui.menu_open
	var store_fill=ui.button("容器",Rect2(40,100,36,22),func():Canteen.apply(ui.arena,index,"fill",true,expected),ui.details)
	store_fill.name="CanteenFillStore"
	store_fill.disabled=not external or amount>=Canteen.State.capacity() or ui.arena.current_grid().count("water")==0
	ui.detail_note("取出净水1份",Vector2(0,126)).size.y=12
	var take=ui.button("背包",Rect2(0,140,36,22),func():Canteen.apply(ui.arena,index,"withdraw",false,expected),ui.details);take.disabled=amount==0;take.name="CanteenWithdrawBag"
	var store_take=ui.button("容器",Rect2(40,140,36,22),func():Canteen.apply(ui.arena,index,"withdraw",true,expected),ui.details);store_take.disabled=not external or amount==0;store_take.name="CanteenWithdrawStore"
	ui.button("丢到脚边",Rect2(0,172,76,22),func():ui.arena.drops.discard(index,1),ui.details)
	for child in ui.details.get_children():
		if child is Button:
			child.add_theme_font_size_override("font_size",9)
			var style:=StyleBoxFlat.new();style.bg_color=Color("293f33");style.set_corner_radius_all(3);style.content_margin_left=3;style.content_margin_right=3;style.content_margin_top=1;style.content_margin_bottom=1
			child.add_theme_stylebox_override("normal",style);var hover:=style.duplicate();hover.bg_color=Color("3c5543");child.add_theme_stylebox_override("hover",hover);child.add_theme_stylebox_override("pressed",hover)
			child.size=Vector2(76 if child.text in ["饮用","丢到脚边"] else 36,22)
