float4 FragOffset(float2 p : TEXCOORD0) : SV_Target
{
    float bands = Stripe(dot(p, Axis) * 13 + _Clock * 0.7, 0.43 * Rise);
    float3 bg = lerp(_Paper, lerp(_Paper, _Ink, 0.68), bands);
    float2 shift = Perp(Axis) * (0.068 + 0.64 * _Decay);
    bg = lerp(bg, _Accent, Mask(p - shift));
    float2 f = Portrait(p);
    float gray = Dots(Turn(p, 0.42) * 75, smoothstep(0.06, 0.86, f.x));
    return Print(lerp(bg, gray.xxx, f.y));
}

float Slice(float2 p, float2 axis, float seed)
{
    float row = floor(dot(p, axis) * (9 + 12 * _Variation.w) + seed);
    return (Hash(row + seed) - 0.5) * _Decay;
}

// Four hand-cut block letters in a single signed distance field.
float Kick(float2 p)
{
    float2 q = abs(p);
    float stem = Box(p + float2(0.865, 0), float2(0.105, 0.5));
    float arm = abs(p.x + 0.77 - q.y * 0.59) - 0.142;
    float k = min(stem, max(arm, q.y - 0.5));
    float i = Box(p + float2(0.245, 0), float2(0.098, 0.5));
    float2 c = p - float2(0.165, 0);
    float cut = Box(c, float2(0.058, 0.294));
    cut = min(cut, Box(c - float2(0.18, 0), float2(0.18, 0.105)));
    float bowl = max(Box(c, float2(0.254, 0.5)), -cut);
    float2 r = p - float2(0.69, 0);
    float last = min(Box(r + float2(0.15, 0), float2(0.105, 0.5)),
                     max(abs(r.x + 0.055 - abs(r.y) * 0.59) - 0.142, q.y - 0.5));
    return min(min(k, i), min(bowl, last));
}

float4 FragKick(float2 p : TEXCOORD0) : SV_Target
{
    float2 axis = Turn(Axis, 0.8 + _Variation.z);
    float2 q = p + Perp(axis) * Slice(p, axis, 71);
    q.x -= q.y * 0.085 + 0.022 * sin(_Clock * 3);
    float d = Kick(q / float2(0.79, 0.91));
    float3 bg = lerp(_Paper, _Accent, Edge(d));
    float m = Mask(p + Perp(Axis) * Slice(p, Axis, 19));
    float3 fg = lerp(_Ink, _Paper, Edge(abs(d) - 0.0027));
    return Print(lerp(bg, fg, m));
}

float2 Lattice(float2 p)
{
    float2 grid = p * 5;
    float2 a = floor(grid);
    float2 b = frac(grid);
    float2 l = sin(a.yx * float2(3.1, 2.4) + _Variation.z * Tau);
    float2 h = sin((a.yx + 1) * float2(3.1, 2.4) + _Variation.z * Tau);
    return p + lerp(l, h, b.yx) * 0.19 * _Decay;
}

float4 FragElastic(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p - Axis * 0.29, _Clock * 0.6);
    q += 0.104 * _Decay * sin(q.yx * 14 + _Clock);
    q /= float2(0.48, 0.45 + 0.22 * _Decay);
    float z = 1 - dot(q, q);
    float3 n = float3(q, sqrt(saturate(z)));
    float3 light = float3(cos(_Clock), sin(_Clock), 0.66);
    float diffuse = saturate(dot(n, normalize(light)));
    float shade = Dots(Turn(p, -0.35) * 58, 0.1 + diffuse * 0.88);
    float3 bg = lerp(_Accent, lerp(_Ink, _Paper, shade), Edge(-z));
    float2 warp = Lattice(p);
    float2 f = Portrait(warp);
    bg = lerp(bg, _Ink, Mask(warp + 0.012 * Axis));
    return Print(lerp(bg, Poster(f.x), f.y));
}

float4 FragOverprint(float2 p : TEXCOORD0) : SV_Target
{
    float2 shift = Axis * (0.025 + 0.21 * _Decay);
    float l = Mask(p - shift);
    float r = Mask(p + shift);
    float3 c = lerp(_Paper, _Accent, l);
    c = lerp(c, lerp(_Accent, _Ink, l), r);
    float2 f = Portrait(p);
    float plate = Stripe(dot(p, Perp(Axis)) * 92 - _Clock, f.x);
    return Print(lerp(c, lerp(_Ink, _Paper, plate), f.y));
}

float4 FragSunburst(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = p + Axis * 0.21;
    float angle = atan2(q.y, q.x) / Tau;
    float rays = Stripe(angle * 26 + _Clock * 0.7 + _Decay * length(q) * 8, 0.5);
    float3 bg = lerp(_Paper, _Accent, rays);
    bg = lerp(bg, _Ink, Edge(length(q) - 0.33 * Rise));
    float2 f = Portrait(p);
    float dots = Dots(Turn(p, -0.6) * 66, smoothstep(0.18, 0.69, f.x));
    float3 fg = lerp(_Ink, _Paper, dots);
    return Print(lerp(bg, fg, f.y));
}

float4 FragCutout(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, 0.28 * Axis.x);
    float wave = 0.075 * sin(q.y * 8 + _Clock);
    float field = abs(q.x + wave) - 0.22 - 0.43 * _Decay;
    float3 bg = lerp(_Paper, _Ink, Edge(field));
    float3 fg = lerp(_Ink, _Paper, Edge(field + 0.015));
    float2 f = Portrait(p);
    fg = lerp(fg, _Accent, Edge(0.55 - f.x));
    return Print(lerp(bg, fg, f.y));
}
