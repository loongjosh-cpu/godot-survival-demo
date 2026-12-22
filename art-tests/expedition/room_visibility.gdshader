shader_type canvas_item;
render_mode unshaded;
uniform vec2 observer;
uniform float sight_radius = 240.0;
uniform int blocker_count = 0;
uniform vec4 blockers[128];
varying vec2 world_point;
void vertex() { world_point = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy; }
bool blocked(vec2 end_point, vec4 box) {
	vec2 d = end_point-observer;
	vec2 safe_d = vec2(abs(d.x)<0.0001 ? 0.0001 : d.x,abs(d.y)<0.0001 ? 0.0001 : d.y);
	vec2 t1 = (box.xy-observer)/safe_d;
	vec2 t2 = (box.zw-observer)/safe_d;
	vec2 low = min(t1,t2); vec2 high = max(t1,t2);
	float enter = max(low.x,low.y); float leave = min(high.x,high.y);
	return leave >= max(enter,0.001) && enter < 0.999 && leave > 0.001;
}
void fragment() {
	bool hidden = distance(observer,world_point) > sight_radius;
	for (int i=0;i<128;i++) {
		if (i>=blocker_count || hidden) { break; }
		if (blocked(world_point,blockers[i])) { hidden = true; }
	}
	// Keep architectural faces readable without revealing the contents behind them.
	for (int i=0;i<128;i++) {
		if (i>=blocker_count) { break; }
		vec4 b = blockers[i];
		if (b.z-b.x > b.w-b.y && b.w-b.y <= 12.1 && world_point.x>=b.x && world_point.x<=b.z && world_point.y>=b.y-36.0 && world_point.y<=b.w) { hidden = false; }
	}
	// Preserve the player's own projected silhouette at a wall edge.
	if (abs(world_point.x-observer.x)<11.0 && world_point.y>observer.y-48.0 && world_point.y<observer.y+3.0) { hidden = false; }
	COLOR = vec4(0.045,0.060,0.052,hidden ? 1.0 : 0.0);
}
