shader_type canvas_item;
render_mode unshaded;

uniform float state_hue : hint_range(0.0,1.0) = 0.99;
uniform float flash : hint_range(0.0,1.0) = 0.0;
uniform float break_progress : hint_range(0.0,1.0) = 0.0;
uniform sampler2D hit_tex : source_color, filter_nearest, repeat_disable;
varying vec4 tint;

void vertex() {
    tint = COLOR;
    // Give the fragments space without rescaling the original shield.
    VERTEX *= 256.0 / 192.0;
    VERTEX.x *= 0.85;
}

vec3 hue_rgb(float hue, float saturation, float value) {
    vec3 p = abs(fract(vec3(hue) + vec3(1.0, 2.0/3.0, 1.0/3.0)) * 6.0 - 3.0);
    return value * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), saturation);
}

void fragment() {
    vec2 p = (UV - vec2(0.5)) * (256.0 / 192.0);
    float original_sector = clamp(floor((atan(p.y,p.x)+PI)/TAU*12.0),0.0,11.0);
    float theta = (original_sector+0.5)/12.0*TAU-PI;
    float distance = break_progress*(0.10+0.045*mod(original_sector*7.0,5.0)/4.0);
    vec2 q = p - vec2(cos(theta),sin(theta))*distance;
    // Slightly straighten the lower arms while preserving the upper arc.
    vec2 source_pos = q;
    float arm_straighten = smoothstep(0.12, 0.35, q.y) * 0.055;
    source_pos.x -= sign(q.x) * arm_straighten;
    vec2 u = source_pos + vec2(0.5);
    float source_sector = clamp(floor((atan(q.y,q.x)+PI)/TAU*12.0),0.0,11.0);
    vec4 c = vec4(0.0);
    if (u.x >= 0.0 && u.x < 1.0 && u.y >= 0.0 && u.y < 1.0 && (break_progress <= 0.0 || original_sector == source_sector)) {
        vec4 base = texture(TEXTURE, u);
        vec4 impact = texture(hit_tex, u);
        c = mix(base, impact, flash);
        float high = max(c.r, max(c.g, c.b));
        float low = min(c.r, min(c.g,c.b));
        float saturation = (high-low)/max(high,0.00001);
        c.rgb = mix(hue_rgb(state_hue,saturation,high),vec3(1.0),flash);
        // Retain the two outer hexagonal rows and remove the lower 90-degree sector.
        float rim = smoothstep(71.0 / 192.0, 73.0 / 192.0, length(source_pos));
        float bottom_gap = step(mix(abs(source_pos.x), 0.33, 0.75), q.y);
        c.a *= rim * (1.0-bottom_gap) * (1.0-break_progress);
    }
    COLOR = c * tint;
}
