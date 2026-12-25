float4 FragNewsprint(float2 p : TEXCOORD0) : SV_Target
{
    float scale = 34 - 22 * _Decay;
    float a = 0.49 + 0.09 * sin(_Clock * 2);
    float2 q = Turn(p, a) * scale;
    float2 f = Portrait(Turn(round(q) / scale, -a));
    float radius = lerp(0.47, 0.09, smoothstep(0.09, 0.85, f.x));
    float dots = Edge(length(Tile(q)) - radius);
    float3 fg = lerp(_Paper, _Ink, dots);
    float3 bg = lerp(_Accent, _Paper, Edge(length(Tile(q)) - 0.074));
    return Print(lerp(bg, fg, Mask(p)));
}

float4 FragDuplex(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, 0.37);
    float2 f = Portrait(p);
    float shift = 0.012 + _Decay * 0.18;
    float2 r = Portrait(p + shift * Axis);
    float3 c = lerp(_Paper, _Accent, r.y);
    float a = Dots(q * 61, 1 - f.x) * f.y;
    float b = Dots(Turn(q, 0.52) * 59 + _Clock * 0.62, r.x) * r.y;
    c = lerp(c, _Paper, b);
    return Print(lerp(c, _Ink, a));
}

float4 FragIntaglio(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, 0.46 * Axis.y);
    float curve = q.y + 0.068 * sin(q.x * 5 + _Clock);
    float2 f = Portrait(p);
    float phase = curve * 74 + _Clock + _Decay * 6 * sin(q.x * 16);
    float ink = Stripe(phase, 1 - smoothstep(0.07, 0.77, f.x));
    float3 bg = lerp(_Paper, _Accent, Stripe(phase / 9, 0.35));
    return Print(lerp(bg, lerp(_Paper, _Ink, ink), f.y));
}

float4 FragCrossStitch(float2 p : TEXCOORD0) : SV_Target
{
    float size = 44 - 27 * _Decay;
    float2 q = p * size;
    float2 f = Portrait(round(q) / size);
    float2 local = Turn(Tile(q), 0.25 * _Variation.w + 0.12 * sin(_Clock));
    float width = 0.03 + 0.14 * (1 - f.x);
    float stitch = abs(abs(local.x) - abs(local.y));
    float stitchMask = Edge(max(stitch - width, Box(local, 0.44)));
    float3 ink = lerp(_Accent, _Paper, Edge(0.41 - f.x));
    float guide = Edge(length(Tile(q)) - 0.046);
    float3 bg = lerp(_Ink, _Accent, guide);
    return Print(lerp(bg, ink, stitchMask * f.y));
}

float4 FragFacet(float2 p : TEXCOORD0) : SV_Target
{
    float scale = 35 - _Decay * 26;
    float2 q = Project(p, Axis) * scale;
    q.x += _Clock * 0.75;
    float2 cell = floor(q);
    float tri = step(1, frac(q.x) + frac(q.y));
    float2 center = cell + (1 + tri) / 3;
    center.x -= _Clock * 0.75;
    float2 f = Portrait((Axis * center.x + Perp(Axis) * center.y) / scale);
    float3 c = Poster(f.x + 0.06 * (tri - 0.5));
    float3 base = lerp(_Paper, _Accent, step(0, sin((cell.x + cell.y) * 0.41)));
    return Print(lerp(base, c, f.y));
}

float4 FragStencil(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Project(p, Axis);
    float2 f = Portrait(p);
    float l = f.x + 0.18 * _Decay - 0.05 * sin(_Clock * 2);
    float slats = Stripe(q.x * 24, 0.18);
    float fill = Edge(l - 0.44);
    float3 c = lerp(_Accent, _Paper, Edge(q.x + 0.37 + _Decay));
    float3 fg = lerp(_Paper, _Ink, fill);
    fg = lerp(fg, _Accent, slats * Edge(l - 0.18));
    return Print(lerp(c, fg, f.y));
}

float4 FragStretch(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Project(p - Anchor(), Axis);
    float edge = 0.18 + 0.096 * sin(_Clock * 3) + 0.52 * _Decay;
    float2 uv = Anchor() + Axis * min(edge, q.x) + Perp(Axis) * q.y;
    float2 f = Portrait(uv);
    float3 bg = lerp(_Ink, _Accent, Edge(q.x - edge));
    float3 fg = lerp(_Ink, _Paper, smoothstep(0.07, 0.82, f.x));
    fg = lerp(fg, Poster(f.x), Edge(edge - q.x));
    return Print(lerp(bg, fg, f.y));
}

float4 FragKeyline(float2 p : TEXCOORD0) : SV_Target
{
    float2 f = Portrait(p);
    float2 shift = Axis * (0.005 + 0.086 * _Decay);
    float a = Portrait(p - shift).x;
    float b = Portrait(p + shift).x;
    float edge = abs(a - b);
    float3 bg = lerp(_Paper, _Accent, Edge(p.y - 0.24 * sin(_Clock * 2)));
    float3 fg = lerp(_Ink, _Paper, Edge(0.135 - edge));
    fg = lerp(fg, _Accent, Edge(0.63 - f.x) * Edge(edge - 0.04));
    return Print(lerp(bg, fg, f.y));
}

float4 FragConfetti(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = p * 37;
    float2 id = round(q);
    float seed = Hash(id.x + 51 * id.y);
    float2 local = Turn(Tile(q), seed * Tau + _Clock * 1.5);
    float2 center = id / 37 + Axis * seed * seed * (0.08 + _Decay * 0.71);
    float2 f = Portrait(center);
    float flakes = Edge(Box(local, float2(0.13, 0.37)));
    float3 bg = lerp(_Ink, _Paper, flakes * f.y);
    float2 front = Portrait(p);
    float3 fg = lerp(_Accent, _Paper, Edge(0.54 - front.x));
    return Print(lerp(bg, fg, front.y * step(seed * _Decay, 0.24)));
}

float4 FragHerringbone(float2 p : TEXCOORD0) : SV_Target
{
    float k = 16 + 7 * Rise;
    float2 q = Turn(p, Axis.x * 0.5) * k;
    float x = q.x + abs(Saw(q.y)) + _Clock * 0.67;
    float2 f = Portrait(p + Axis * Saw(q.y) * 0.4 * _Decay);
    float3 bg = lerp(_Ink, _Accent, Stripe(x / 3, 0.5));
    float mark = Stripe(x, saturate(0.23 + 0.95 * f.x));
    return Print(lerp(bg, lerp(_Ink, _Paper, mark), f.y));
}
