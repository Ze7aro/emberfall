shader_type canvas_item;

// Gives a still prop some life: flames that lick, runes and crystals that
// breathe, branches that sway. Moves at a few steps per second, like the
// sprites. See decor_motion.gd for the values of each prop.

uniform float glow = 0.0;       // how much the bright, vivid pixels pulse
uniform float glow_speed = 2.0;
uniform float flame = 0.0;      // sideways push of the flame, in widths
uniform float flame_base = 0.5; // where the flame starts (0 top, 1 bottom)
uniform float sway = 0.0;       // sideways push of the top, in widths
uniform float violet = 0.0;     // turns cyan into violet, whites stay

varying float phase;

void vertex() {
	// Each prop on its own beat.
	vec2 at = MODEL_MATRIX[3].xy;
	phase = fract(sin(dot(floor(at), vec2(12.9898, 78.233))) * 43758.5453) * 6.2831;
}

void fragment() {
	float t = floor(TIME * 12.0) / 12.0;
	vec2 uv = UV;
	float up = clamp((flame_base - UV.y) / max(flame_base, 0.01), 0.0, 1.0);
	if (flame > 0.0) {
		uv.x += (sin(UV.y * 16.0 + t * 7.0 + phase) + 0.6 * sin(UV.y * 31.0 + t * 11.0)) * flame * up;
		uv.y -= up * flame_base * (0.08 + 0.08 * sin(t * 6.0 + phase));
	}
	uv.x += sin(t * 1.6 + phase) * sway * (1.0 - UV.y) * (1.0 - UV.y);
	vec4 color = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0) {
		color.a = 0.0;
	}
	float top = max(color.r, max(color.g, color.b));
	float low = min(color.r, min(color.g, color.b));
	float vivid = smoothstep(0.5, 0.8, top) * smoothstep(0.3, 0.6, (top - low) / max(top, 0.01));
	color.rgb *= 1.0 + vivid * glow * sin(t * glow_speed + phase);
	color.rg = mix(color.rg, color.gr, violet);
	COLOR = color;
}
