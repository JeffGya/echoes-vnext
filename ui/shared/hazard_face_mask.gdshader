shader_type canvas_item;
// Keeps only the grid diamond of a centred top-face sprite; the wall pixels under its lower edges are cut.
uniform vec2 half_diamond = vec2(64.0, 32.0);
varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float d = abs(local_pos.x) / half_diamond.x + abs(local_pos.y) / half_diamond.y;
	COLOR.a *= clamp((1.0 - d) * half_diamond.y, 0.0, 1.0);
}
