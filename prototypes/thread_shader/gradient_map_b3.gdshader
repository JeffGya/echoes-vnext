// B3: one shared material. The row of the palette texture comes from the sprite's
// self_modulate.r (row / 255). Alpha is not touched, so a crossfade can use modulate.a.
shader_type canvas_item;
#include "res://prototypes/thread_shader/gradient_ramp.gdshaderinc"

uniform sampler2D palette : filter_nearest, repeat_disable;
uniform float rows = 30.0;
uniform vec3 stops = vec3(0.12, 0.52, 0.90);
uniform vec2 cut = vec2(0.09, 0.15);
uniform vec4 outline_col : source_color = vec4(0.168627, 0.086275, 0.031373, 1.0);

varying vec4 vcol;
void vertex() { vcol = COLOR; }

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float row = floor(vcol.r * 255.0 + 0.5);
	float v = (row + 0.5) / rows;
	vec3 a = texture(palette, vec2(0.1667, v)).rgb;
	vec3 b = texture(palette, vec2(0.5, v)).rgb;
	vec3 c = texture(palette, vec2(0.8333, v)).rgb;
	COLOR = vec4(gradient_ramp(t.r, a, b, c, stops, cut, outline_col.rgb), t.a * vcol.a);
}
