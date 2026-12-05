// B1: colours are ordinary uniforms; one ShaderMaterial per virtue x tier.
shader_type canvas_item;
#include "res://prototypes/thread_shader/gradient_ramp.gdshaderinc"

uniform vec4 shadow_col : source_color = vec4(0.2, 0.1, 0.05, 1.0);
uniform vec4 mid_col : source_color = vec4(0.6, 0.45, 0.3, 1.0);
uniform vec4 high_col : source_color = vec4(0.95, 0.85, 0.7, 1.0);
uniform vec3 stops = vec3(0.12, 0.52, 0.90);
uniform vec2 cut = vec2(0.09, 0.15);
uniform vec4 outline_col : source_color = vec4(0.168627, 0.086275, 0.031373, 1.0);
uniform bool identity = false;

varying vec4 vcol;
void vertex() { vcol = COLOR; }

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec3 rgb;
	if (identity) {
		rgb = mix(outline_col.rgb, t.rgb, smoothstep(cut.x, cut.y, t.r));
	} else {
		rgb = gradient_ramp(t.r, shadow_col.rgb, mid_col.rgb, high_col.rgb, stops, cut, outline_col.rgb);
	}
	COLOR = vec4(rgb, t.a * vcol.a);
}
