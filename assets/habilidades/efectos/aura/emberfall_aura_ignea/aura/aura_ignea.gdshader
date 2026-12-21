shader_type canvas_item;
render_mode unshaded;

uniform float phase : hint_range(0.0,1.0) = 0.0;
uniform float vertical_ratio : hint_range(0.4,1.0) = 0.90;
uniform float effect_opacity : hint_range(0.0,1.0) = 1.0;
varying vec4 sprite_tint;

void vertex() {
    sprite_tint = COLOR;
}

float hash1(float index) {
    return fract(sin(index * 127.1 + 31.7) * 43758.5453);
}

void fragment() {
    // Snap to original pixel grid. Never obscure the central play area.
    vec2 p = (floor(UV * 256.0) + 0.5) / 256.0 - 0.5;
    p.y /= vertical_ratio;
    float r = length(p);
    float a = atan(p.y,p.x);
    float ang = a / TAU + 0.5;
    float cell = floor(ang * 24.0);
    float local = fract(ang * 24.0);
    float base = 0.352 + 0.004*sin(a*9.0+TAU*phase)+0.003*cos(a*17.0-2.0*TAU*phase);
    float theta = TAU*(phase+hash1(cell));
    float h = (0.024+0.035*hash1(cell+62.0))*(0.7+0.3*sin(theta));
    float shift = 0.11*sin(theta+0.5)*clamp((r-base)/0.06,0.0,1.0);
    float peak = pow(max(0.0,sin(PI*fract(local+shift))),3.7);
    float outer = base+0.011+h*peak;
    float inner = base-0.011+0.002*sin(a*19.0-TAU*phase);
    vec4 c = vec4(0.0);

    if (r>inner-0.014 && r<outer+0.014) c = vec4(111.0,32.0,19.0,42.0)/255.0;
    if (r>=inner-0.004 && r<=outer+0.005) c = vec4(121.0,39.0,24.0,155.0)/255.0;
    if (r>=inner && r<=outer) c = vec4(191.0,61.0,28.0,235.0)/255.0;
    if (r>=inner+0.004 && r<=base+0.005+(outer-base)*0.62) c = vec4(244.0,108.0,32.0,255.0)/255.0;
    if (r>=base-0.003 && r<=base+0.004+(outer-base)*0.29) c = vec4(255.0,177.0,54.0,255.0)/255.0;
    bool bright = sin(a*23.0+TAU*phase)+cos(a*37.0-2.0*TAU*phase)>-0.5;
    if (r>=base-0.001 && r<=base+0.004 && bright) c = vec4(255.0,222.0,105.0,255.0)/255.0;

    // One sparse ember candidate per angular cell, no particle-node allocation.
    float life = fract(phase+hash1(cell+15.0));
    float ea = (cell+0.23+0.54*hash1(cell+41.0)+0.15*sin(TAU*life+theta))/24.0;
    float er = base+0.028+0.072*life;
    float d = length(vec2((ang-ea)*TAU*max(r,0.1), r-er));
    bool ember = d<(0.0045-0.0015*life) && life>0.04 && life<0.92 && hash1(cell+7.0)>0.21;
    if (ember) c = vec4(248.0,140.0,43.0,220.0)/255.0;
    if (ember && d<0.0022 && life<0.6) c = vec4(255.0,220.0,118.0,245.0)/255.0;
    c.a *= effect_opacity;
    COLOR = c * sprite_tint;
}
