extends RefCounted
## Finish a real graphical frame without an unbounded signal wait when macOS
## occludes a test window. Does not change gameplay, pause or focus state.
## https://docs.godotengine.org/en/stable/classes/class_renderingserver.html#class-renderingserver-method-force-draw
static func draw(tree: SceneTree) -> bool:
	if DisplayServer.get_name()=="headless": return false
	await tree.process_frame
	var completed := [false]
	var on_draw := func() -> void: completed[0] = true
	RenderingServer.frame_post_draw.connect(on_draw,CONNECT_ONE_SHOT)
	RenderingServer.force_draw()
	for _frame in range(3):
		if completed[0]: break
		await tree.process_frame
	if RenderingServer.frame_post_draw.is_connected(on_draw):
		RenderingServer.frame_post_draw.disconnect(on_draw)
	return bool(completed[0])
