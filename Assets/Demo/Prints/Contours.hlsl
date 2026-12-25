sampler2D _Distance;

float DistanceToPose(float2 p)
{
    return tex2D(_Distance, Source(p)).r / _Crop.z;
}

float4 FragTopography(float2 p : TEXCOORD0) : SV_Target
{
    float d = DistanceToPose(p);
    float k = d * (14 + 22 * _Decay) - _Clock * 1.32;
    float major = Stripe(k / 4, 0.063);
    float minor = Stripe(k, 0.075);
    float3 bg = lerp(_Ink, _Accent, minor);
    bg = lerp(bg, _Paper, major);
    float2 f = Portrait(p);
    float3 fg = lerp(_Paper, _Accent, Edge(f.x - 0.4));
    return Print(lerp(bg, fg, f.y));
}

float4 FragDieCut(float2 p : TEXCOORD0) : SV_Target
{
    float2 shadow = p - Axis * (0.036 + 0.4 * _Decay);
    float grid = Stripe(dot(p, Axis) * 23 + _Clock, 0.12);
    float3 bg = lerp(_Accent, lerp(_Accent, _Ink, 0.3), grid);
    bg = lerp(bg, _Ink, Edge(DistanceToPose(shadow) - 0.027));
    bg = lerp(bg, _Paper, Edge(DistanceToPose(p) - 0.026));
    float2 f = Portrait(p);
    return Print(lerp(bg, Poster(f.x), f.y));
}

float4 FragInflate(float2 p : TEXCOORD0) : SV_Target
{
    float d = DistanceToPose(p) - _Decay * 0.11;
    float bevel = saturate(-d * 18);
    float2 slope = float2(ddx(d), ddy(d)) / Pixel;
    float3 normal = normalize(float3(slope * (1 - bevel), 0.23 + bevel));
    float3 light = float3(cos(_Clock * 2), sin(_Clock * 2), 0.45);
    float h = saturate(0.35 + 0.65 * dot(normal, light));
    float3 model = lerp(_Ink, _Accent, h);
    model = lerp(model, _Paper, smoothstep(0.8, 0.98, h));
    return Print(lerp(_Paper, model, Edge(d)));
}

float4 FragRipple(float2 p : TEXCOORD0) : SV_Target
{
    float d = DistanceToPose(p);
    float k = frac(d * 4.4 - 0.32 * _Clock + 0.7 * _Decay);
    float3 waves = lerp(_Paper, _Accent, smoothstep(0.06, 0.93, k));
    waves = lerp(waves, _Ink, Edge(k - 0.055));
    float2 f = Portrait(p);
    float h = Dots(Turn(p, 0.32) * 67, f.x);
    return Print(lerp(waves, lerp(_Ink, _Paper, h), f.y));
}

float4 FragSkeleton(float2 p : TEXCOORD0) : SV_Target
{
    float d = DistanceToPose(p);
    float scan = 0.5 + 0.5 * cos(19 * dot(p, Axis) + _Clock * 6);
    float shell = 0.008 + scan * 0.009 + 0.15 * _Decay;
    float3 c = lerp(_Ink, _Accent, Edge(abs(d) - shell));
    c = lerp(c, _Paper, Edge(abs(d) - 0.003));
    float2 f = Portrait(p);
    float detail = length(float2(ddx(f.x), ddy(f.x)));
    float hatch = Stripe(p.y * 84 + _Clock, 0.3);
    float strokes = smoothstep(0.05, 0.1, detail) * f.y;
    return Print(lerp(c, _Paper, max(strokes, hatch * f.y * f.x)));
}

float4 FragBassline(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Project(p, Axis);
    float phase = q.x * 42 - _Clock * 0.4;
    float2 center = p - Axis * Saw(phase) / 42;
    float d = DistanceToPose(center);
    float amplitude = exp(-abs(d) * 9);
    float y = q.y + amplitude * (0.055 + 0.17 * _Decay) * sin(phase * 1.7 + _Clock);
    float bar = Stripe(phase, 0.69) * Stripe(y * 25, 0.82);
    float3 fg = lerp(_Accent, _Paper, Edge(d));
    float density = saturate(amplitude + 0.34);
    return Print(lerp(_Ink, fg, bar * density));
}

float4 FragSolarize(float2 p : TEXCOORD0) : SV_Target
{
    float d = DistanceToPose(p);
    float k = saturate(0.5 - 4 * d + 0.13 * sin(_Clock * 3) + _Decay * 0.44);
    float3 c = lerp(_Ink, _Accent, saturate(2 * k));
    c = lerp(c, _Paper, saturate(2 * k - 1));
    float2 f = Portrait(p);
    float rim = Edge(abs(d) - 0.005);
    c = lerp(c, _Ink, f.y * Edge(0.53 - f.x));
    return Print(lerp(c, _Paper, rim));
}

float4 FragTessera(float2 p : TEXCOORD0) : SV_Target
{
    float size = 28 - 18 * _Decay;
    float2 q = Turn(p, 0.13 * sin(_Clock)) * size;
    float2 center = Turn(round(q) / size, -0.13 * sin(_Clock));
    float d = DistanceToPose(center);
    float2 uv = Tile(q);
    float2 g = float2(DistanceToPose(center + float2(0.01, 0)),
                      DistanceToPose(center + float2(0, 0.01))) - d;
    float2 direction = normalize(g + 0.000001);
    float2 axes = Project(uv, direction);
    float stroke = Edge(Box(axes, float2(0.08 + 0.17 * exp(-abs(d) * 16), 0.41)));
    float3 c = lerp(_Accent, _Paper, Edge(d));
    return Print(lerp(_Ink, c, stroke));
}
