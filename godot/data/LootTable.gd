class_name LootTable
extends Resource
## 《潮间带》加权掉落表。基于传入的 RandomNumberGenerator 做一次加权抽取，
## 完全由 rng.state 决定，相同 seed/state 序列确定。

## 单条加权条目。用于 Inspector 中编辑 entries。
class LootEntry extends Resource:
	@export var item: ItemData
	@export var weight: float = 1.0

@export var entries: Array = []

## 按权重随机返回一个 ItemData。空表或总权重<=0时返回 null。
## 仅使用 rng.randf()，保证 seeded/deterministic。
func pick(rng: RandomNumberGenerator) -> ItemData:
	if entries.is_empty():
		return null
	if rng == null:
		return null

	var total_weight := 0.0
	for e in entries:
		var w := _weight_of(e)
		if w > 0.0 and _item_of(e) != null:
			total_weight += w
	if total_weight <= 0.0:
		return null

	var r := rng.randf() * total_weight
	for e in entries:
		var it := _item_of(e)
		if it == null:
			continue
		var w := _weight_of(e)
		if w <= 0.0:
			continue
		r -= w
		if r <= 0.0:
			return it
	# 浮点误差兜底：返回最后一个有效条目
	for i in range(entries.size() - 1, -1, -1):
		var it2 := _item_of(entries[i])
		if it2 != null and _weight_of(entries[i]) > 0.0:
			return it2
	return null


func _item_of(e: Variant) -> ItemData:
	if e == null:
		return null
	if e is ItemData:
		return e as ItemData
	if e is Dictionary:
		var d: Dictionary = e as Dictionary
		for k in ["item", "data", "item_data", "resource"]:
			if d.has(k) and d[k] is ItemData:
				return d[k] as ItemData
		return null
	# Resource / LootEntry 情况：尝试读取 item / data 属性
	if e is Resource:
		var res: Resource = e as Resource
		if "item" in res and res.get("item") is ItemData:
			return res.get("item") as ItemData
		if "data" in res and res.get("data") is ItemData:
			return res.get("data") as ItemData
		if "item_data" in res and res.get("item_data") is ItemData:
			return res.get("item_data") as ItemData
	return null


func _weight_of(e: Variant) -> float:
	if e == null:
		return 0.0
	if e is ItemData:
		return 1.0
	if e is Dictionary:
		var d: Dictionary = e as Dictionary
		for k in ["weight", "w", "chance", "prob"]:
			if d.has(k):
				return float(d[k])
		return 1.0
	if e is Resource:
		var res: Resource = e as Resource
		if "weight" in res:
			return float(res.get("weight"))
		if "w" in res:
			return float(res.get("w"))
		if "chance" in res:
			return float(res.get("chance"))
	return 1.0
