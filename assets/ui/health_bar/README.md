# Health bar

Approved V5 channel and V3 rounded fill. Use two Godot `NinePatchRect` nodes with horizontal stretch set to **Tile Fit**.

| Texture | Left | Top | Right | Bottom |
|---|---:|---:|---:|---:|
| `channel.png` | 64 | 40 | 64 | 40 |
| `fill.png` | 32 | 16 | 24 | 16 |

Margins are in pixels. At 116 px high, inset the fill 18 px on all sides. Tint the greyscale fill with `self_modulate`.

Apply `rounded_fill.gdshader` to the fill with a separate material per bar. Set `extent` to the full inner size in pixels and `fraction` to health from 0 to 1. Keep the fill node at full size. **Hide it at zero** because the shader makes low health more visible.
