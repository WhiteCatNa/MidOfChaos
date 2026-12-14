extends RefCounted
## Read the standing point of the requested fishing site from the actual
## save layout. The marker over the water is the cast point, not the path.
static func standing(bridge: Object, id: String = "fish_ocean") -> Vector2:
	var state: Dictionary = bridge.snapshot()
	for site: Dictionary in state.layout_geometry.fish_sites:
		if site.id==id and site.standing is Vector2 and site.standing.is_finite():
			return site.standing
	push_error("No fishing site in the active layout: "+id)
	return Vector2.INF
