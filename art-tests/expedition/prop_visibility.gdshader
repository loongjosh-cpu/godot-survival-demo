shader_type canvas_item;
render_mode unshaded;
uniform vec2 observer;
uniform float sight_radius = 240.0;
uniform int blocker_count = 0;
uniform vec4 blockers[128];
varying vec2 world_point;
void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
bool blocked(vec2 point, vec4 box) {
	vec2 delta = point - observer;
	float enter = 0.0;
	float leave = 1.0;
	for (int axis = 0; axis < 2; axis++) {
		if (abs(delta[axis]) < 0.0001) {
			if (observer[axis] < box[axis] || observer[axis] > box[axis+2]) { return false; }
		} else {
			float a = (box[axis] - observer[axis]) / delta[axis];
			float b = (box[axis+2] - observer[axis]) / delta[axis];
			enter = max(enter, min(a,b));
			leave = min(leave, max(a,b));
			if (leave < enter) { return false; }
		}
	}
	return leave >= enter;
}
void fragment() {
	bool hidden = distance(observer, world_point) > sight_radius;
	for (int i = 0; i < 128; i++) {
		if (i >= blocker_count || hidden) { break; }
		hidden = blocked(world_point, blockers[i]);
	}
	if (hidden) { COLOR.a = 0.0; }
}
