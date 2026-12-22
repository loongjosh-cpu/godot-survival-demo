extends RefCounted
const State=preload("res://expedition/armor_state.gd")
static func render(ui) -> void:
	var work=ui.arena.armor_work;var id: String=work.selected_station
	ui.panel.position=Vector2(12,8);ui.panel.size=Vector2(456,254)
	ui.label("缝纫台 · 护甲维护",Vector2(12,8)).add_theme_font_size_override("font_size",12)
	ui.button("返回",Rect2(388,6,56,23),func():ui.back())
	if work.jobs.has(id):
		var job: Dictionary=work.jobs[id]
		ui.label(("修补" if job.kind=="repair" else "拆解")+ui.Items.info(job.armor.id).name,Vector2(16,48))
		ui.label("进度 %.0f%% · 关闭后回台旁长按E" % (job.progress*100),Vector2(16,76)).add_theme_font_size_override("font_size",10)
		ui.label(State.detail(job.armor),Vector2(16,105)).add_theme_font_size_override("font_size",10)
		ui.button("继续工作",Rect2(16,193,130,26),ui.back)
		ui.button("取消并退回",Rect2(162,193,130,26),func():work.cancel(id));return
	var scroll:=ScrollContainer.new();scroll.position=Vector2(12,39);scroll.size=Vector2(190,201);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;ui.panel.add_child(scroll)
	var column:=VBoxContainer.new();column.size_flags_horizontal=Control.SIZE_EXPAND_FILL;column.add_theme_constant_override("separation",6);scroll.add_child(column)
	var count:=0
	for i in range(ui.arena.bag.entries.size()):
		var entry: Dictionary=ui.arena.bag.entries[i]
		if not State.is_armor(entry.id):continue
		State.ensure(entry);count+=1
		var pick:=Button.new();pick.name="ArmorInstance%d" % i;pick.text=ui.Items.info(entry.id).name+"\n%.1f / %.1f" % [entry.armor.current,entry.armor.maximum];pick.icon=ui.icon(entry.id);pick.expand_icon=true;pick.add_theme_constant_override("icon_max_width",28);pick.custom_minimum_size=Vector2(174,43);pick.add_theme_font_size_override("font_size",10);pick.toggle_mode=true;pick.button_pressed=work.selected_index==i;column.add_child(pick)
		pick.pressed.connect(func():work.selected_index=i;ui.rebuild())
	if count==0:ui.label("背包中没有护甲\n已装备护甲请先卸下",Vector2(14,53)).add_theme_font_size_override("font_size",10)
	var index: int=work.selected_index
	if index<0 or index>=ui.arena.bag.entries.size() or not State.is_armor(ui.arena.bag.entries[index].id):
		ui.label("选择需要处理的护甲",Vector2(224,52)).add_theme_font_size_override("font_size",10);return
	var item: Dictionary=ui.arena.bag.entries[index]
	var title=ui.label(ui.Items.info(item.id).name,Vector2(222,42));ui.Items.paint_name(title,item.id)
	var detail=ui.label(State.detail(item),Vector2(222,66));detail.add_theme_font_size_override("font_size",9)
	var patch:=OptionButton.new();patch.position=Vector2(222,118);patch.size=Vector2(210,24);patch.add_item("基础修补料 · +50");patch.add_item("高级修补料 · +100");patch.select(1 if work.patch_id=="advanced_armor_patch" else 0);patch.item_selected.connect(func(n):work.patch_id="advanced_armor_patch" if n==1 else "basic_armor_patch");ui.panel.add_child(patch)
	ui.label("份数",Vector2(222,153)).add_theme_font_size_override("font_size",10)
	var number:=SpinBox.new();number.position=Vector2(263,148);number.size=Vector2(70,24);number.min_value=1;number.max_value=6;number.value=work.patch_count;number.value_changed.connect(func(value):work.patch_count=int(value));ui.panel.add_child(number)
	ui.button("修补",Rect2(222,187,100,26),func():work.start(id,index,"repair",work.patch_id,work.patch_count))
	ui.button("拆解…",Rect2(332,187,100,26),func():work.confirm_salvage(id,index))
	ui.label("修补每份10分/精力2 · 开工后长按E",Vector2(222,223)).add_theme_font_size_override("font_size",8)
