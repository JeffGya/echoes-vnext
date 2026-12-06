// GL Compatibility. Grey ball master -> 3-stop ramp. One shared material; colours are per-node instance uniforms.
// Instance uniforms need a node that supports them (Sprite2D, TextureRect, Control all do in 4.6).
shader_type canvas_item;
#include "res://assets/ui/thread/gradient_ramp.gdshaderinc"

instance uniform vec4 shadow_col : source_color = vec4(0.2, 0.2, 0.2, 1.0);
instance uniform vec4 mid_col : source_color = vec4(0.5, 0.5, 0.5, 1.0);
instance uniform vec4 high_col : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform vec3 stops = vec3(0.12, 0.52, 0.90);
uniform vec2 cut = vec2(0.09, 0.15);
uniform vec4 outline_col : source_color = vec4(0.17, 0.09, 0.03, 1.0);

varying vec4 vcol;
void vertex() { vcol = COLOR; }

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(gradient_ramp(t.r, shadow_col.rgb, mid_col.rgb, high_col.rgb, stops, cut, outline_col.rgb), t.a * vcol.a);
}
