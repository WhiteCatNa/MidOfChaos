extends RefCounted
## Inspect the actual tree behind a Core prompt. The upper branches and
## the bowl are independent, and Core always takes ripe fruit first.

static func current(state: Dictionary, prompt: Dictionary) -> Dictionary:
	var trees: Variant=state.get("fruit_trees")
	if not trees is Array or not prompt.get("index") is int: return {}
	for t: Variant in trees:
		if t is Dictionary and t.get("index")==prompt.index: return t
	return {}

static func hint(state: Dictionary, prompt: Dictionary) -> String:
	var t:=current(state,prompt)
	if t.is_empty(): return "E 查看果树"
	if t.get("stage")!=3:
		return "树苗旁要留出八格空地" if t.get("blocked")==true else "树苗还在长"
	var sap:=str(t.get("sap_name","树液"))
	if t.get("fruit_ready")==true:
		if t.get("sap_ready")==true: return "E 摘果 · 长按再收树液"
		return "E 摘果"
	if t.get("sap_ready")==true: return "E 取%s · 碗满了" % sap
	if t.get("tapped")==true: return "铜碗已挂好 · 明早再来"
	return "E 挂铜碗 · 明早收%s" % sap
