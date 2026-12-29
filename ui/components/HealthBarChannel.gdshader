shader_type canvas_item;
// Tile Fit wraps UV at each tile edge, so the mip level there is chosen from the jump and a dark line shows.
// The gradient is taken from the vertex position, which does not jump.

varying vec2 point;
varying vec4 tint;

void vertex() {
	point = VERTEX;
	tint = COLOR;
}

void fragment() {
	COLOR = tint * textureGrad(TEXTURE, UV, dFdx(point) * TEXTURE_PIXEL_SIZE, dFdy(point) * TEXTURE_PIXEL_SIZE);
}
