class_name JournalData
extends RefCounted
## Journal page data only. Unlock logic is a later iteration.

var pages: Array[Dictionary] = [
	{"id": "open", "title": "开篇", "body": "孩子，铺子和滩涂都交给你了。", "unlocked": true},
	{"id": "tide", "title": "潮汐", "body": "这片海一天两涨两落，但不是按钟点来的。", "unlocked": false},
]
