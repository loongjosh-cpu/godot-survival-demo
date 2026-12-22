extends RefCounted
const IDS = ["desk_drawer","filing_cabinet","student_cabinet","material_cabinet","tool_chest","medical_cabinet","student_cabinet","supply_crate","desk_drawer","tool_chest","lab_cabinet","material_cabinet","filing_cabinet","safe","student_cabinet","lab_cabinet"]
const TYPES = {
	"desk_drawer":{"name":"课桌抽屉","prefix":"container-desk","dedicated":true},
	"student_cabinet":{"name":"学生储物柜","prefix":"cabinet","dedicated":true},
	"filing_cabinet":{"name":"文件柜","prefix":"container-file","dedicated":true},
	"material_cabinet":{"name":"材料柜","prefix":"container-material","dedicated":true},
	"tool_chest":{"name":"工具箱","prefix":"container-tool","dedicated":true},
	"medical_cabinet":{"name":"药柜","prefix":"medical","dedicated":true},
	"supply_crate":{"name":"补给箱","prefix":"container-supply","dedicated":true},
	"lab_cabinet":{"name":"实验器材柜","prefix":"container-lab","dedicated":true},
	"safe":{"name":"保险柜","prefix":"container-safe","dedicated":true},
	"computer_case":{"name":"电脑主机","prefix":"container-tool","dedicated":false},
	"medical_case":{"name":"医药箱","prefix":"medical","dedicated":false},
	"travel_bag":{"name":"旅行袋","prefix":"cabinet","dedicated":false},
	"kitchen_cupboard":{"name":"橱柜","prefix":"container-material","dedicated":false}}
static func info(id: String) -> Dictionary: return TYPES.get(id,TYPES.student_cabinet)
