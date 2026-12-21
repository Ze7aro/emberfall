shader_type canvas_item;
render_mode unshaded;

uniform sampler2D complete_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D activated_tex : source_color, filter_nearest, repeat_disable;
uniform float border_progress : hint_range(0.0, 1.0) = 0.0;
uniform float details_opacity : hint_range(0.0, 1.0) = 0.0;
uniform float activation : hint_range(0.0, 1.0) = 0.0;
varying vec4 sprite_tint;

void vertex() {
    sprite_tint = COLOR;
}

vec4 crossfade(vec4 a, vec4 b, float weight) {
    float alpha = mix(a.a, b.a, weight);
    vec3 rgb = mix(a.rgb * a.a, b.rgb * b.a, weight) / max(alpha, 0.00001);
    return vec4(rgb, alpha);
}

void fragment() {
    vec2 p = UV - vec2(0.5);
    float angle = fract(atan(p.x, -p.y) / TAU + 1.0);
    float reveal = step(angle, border_progress);
    if (border_progress <= 0.0) {
        reveal = 0.0;
    }
    vec4 border = texture(TEXTURE, UV);
    border.a *= reveal;
    vec4 complete = texture(complete_tex, UV);
    vec4 activated = texture(activated_tex, UV);
    COLOR = crossfade(crossfade(border, complete, details_opacity), activated, activation) * sprite_tint;
}
