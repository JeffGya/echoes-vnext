shader_type canvas_item;

uniform vec2 extent = vec2(1370.0, 80.0);
uniform float fraction : hint_range(0.0, 1.0) = 0.65;
varying vec2 point;
varying vec4 tint;

void vertex() {
	point = VERTEX;
	tint = COLOR;
}

float corner(float y, float radius) {
	float dy = max(0.0, radius - y);
	return radius - sqrt(max(0.0, radius * radius - dy * dy));
}

void fragment() {
	float y = point.y / extent.y;
	float edge = min(y, 1.0 - y) * 80.0;
	float left = corner(edge, y < 0.5 ? 26.0 : 23.0);
	float right = extent.x - corner(edge, y < 0.5 ? 21.0 : 25.0);
	// Keep a rounded patch of paint at low health, easing back to true width.
	float span = extent.x * fraction;
	float width = span + 32.0 * exp(-span / 58.0) * (1.0 - fraction);
	float ink = min(13.0, width * 0.18);
	// The paint and ink follow the same curve as the channel's right end.
	float radius = y < 0.5 ? 21.0 : 25.0;
	float bend = corner(edge, radius) * min(1.0, width / 64.0);
	float tip = width - bend;
	float aa = max(fwidth(point.x), 1.0);
	// Read the horizontal paint at native scale and sample the ink separately.
	float u = 64.0 + mod(point.x, 1280.0);
	// Gradients from the position, not from u: u wraps, and a mip chosen from the jump draws a dark line.
	vec2 gx = vec2(dFdx(point.x) / 1400.0, dFdx(y));
	vec2 gy = vec2(dFdy(point.x) / 1400.0, dFdy(y));
	vec4 paint = textureGrad(TEXTURE, vec2(u / 1400.0, y), gx, gy);
	float ink_x = clamp((point.x - tip) / ink, -1.0, 0.0);
	vec4 line = textureGrad(TEXTURE, vec2((1399.5 + 14.0 * ink_x) / 1400.0, y), gx, gy);
	float band = smoothstep(tip - ink - aa, tip - ink + aa, point.x);
	band *= 1.0 - smoothstep(0.975, 1.0, fraction);
	vec4 color = mix(paint, line, band);
	float inside = min(point.x - left, min(right, tip) - point.x);
	color.a *= smoothstep(-0.5 * aa, 0.5 * aa, inside);
	COLOR = tint * color;
}
