// Shared ramp maths. Stops and outline settings arrive as uniforms in each shader.
vec3 gradient_ramp(float x, vec3 a, vec3 b, vec3 c, vec3 stops, vec2 cut, vec3 outline) {
	vec3 col;
	if (x <= stops.x) {
		col = a;
	} else if (x <= stops.y) {
		col = mix(a, b, (x - stops.x) / (stops.y - stops.x));
	} else if (x <= stops.z) {
		col = mix(b, c, (x - stops.y) / (stops.z - stops.y));
	} else {
		col = c;
	}
	float w = smoothstep(cut.x, cut.y, x);
	return mix(outline, col, w);
}
