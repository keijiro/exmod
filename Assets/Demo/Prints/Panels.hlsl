// Wrap the picture as a sheet of reversible ink. Each panel has its own
// local coordinates, but all the crops share a single tracked focal point.
float4 FragTriptych(float2 p : TEXCOORD0) : SV_Target
{
    float col = floor(p.x * 3 / Aspect + 0.5);
    float2 q = p - float2(col * Aspect / 3, 0);
    q.x *= 1 - abs(col) * 2;
    q.y += col * (0.72 * _Decay + 0.04 * sin(_Clock * 2));
    float2 f = Portrait(q * (1 - abs(col) * 0.31) + float2(Anchor().x, 0));
    float3 bg = col < 0 ? _Accent : (col > 0 ? _Ink : _Paper);
    float3 fg = col < 0 ? _Paper : (col > 0 ? _Accent : _Ink);
    float key = col == 0 ? Dots(Turn(p, 0.38) * 81, f.x) : Edge(0.53 - f.x);
    float3 highlight = col < 0 ? _Ink : (col > 0 ? _Paper : _Accent);
    return Print(lerp(bg, lerp(fg, highlight, key), f.y));
}

float4 FragContact(float2 p : TEXCOORD0) : SV_Target
{
    float2 g = (Canvas(p) - 0.5) * 3;
    g.x += sin(_Clock * 1.3) * 0.12 + sign(round(g.y)) * _Decay;
    float2 cell = floor(g + 0.5);
    float key = frac((cell.x - cell.y) / 3 + 0.1);
    float2 q = Tile(g);
    float2 f = Portrait(q * float2(Aspect, 1) * (1 - 0.45 * key));
    float3 bg = key < 0.33 ? _Paper : (key < 0.67 ? _Ink : _Accent);
    float3 fg = key < 0.33 ? _Accent : (key < 0.67 ? _Paper : _Ink);
    float c = f.y * (0.6 + 0.4 * Edge(0.36 - f.x));
    float rim = Edge(Box(q, 0.485));
    return Print(lerp(_Ink, lerp(bg, fg, c), rim));
}

float4 FragTwins(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = float2(abs(p.x) - 0.41 + 0.27 * _Decay, p.y);
    float2 f = Portrait(q * float2(-0.86, 0.86) + float2(Anchor().x, 0));
    float halo = Edge(abs(length(q) - 0.34 - 0.04 * sin(_Clock * 4)) - 0.05);
    float3 bg = lerp(_Paper, _Accent, halo);
    float3 fg = lerp(_Ink, _Accent, Edge(0.58 - f.x));
    return Print(lerp(bg, fg, f.y));
}

float4 FragShutters(float2 p : TEXCOORD0) : SV_Target
{
    float u = p.x * 9 + sin(_Clock) * 0.55;
    float dir = frac(floor(u) * 0.5) * 4 - 1;
    float2 q = p;
    q.y += dir * (0.045 + 0.77 * _Decay);
    float2 f = Portrait(q * (dir < 0 ? 0.64 : 1));
    float3 bg = dir < 0 ? _Ink : _Paper;
    float3 fg = dir < 0 ? _Paper : _Ink;
    return Print(lerp(bg, lerp(fg, _Accent, Edge(0.48 - f.x)), f.y));
}

float4 FragLoupes(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = p - float2(0.04 * cos(_Clock * 2), 0);
    float2 cell = round(q * 2.4);
    float2 local = q - cell / 2.4;
    float d = length(local);
    float w = Hash(cell.x + 7 * cell.y);
    float rad = 0.196 * saturate(Rise * 1.7 - w * 0.65);
    float2 f = Portrait(p * 0.64 + local * (0.45 - d * 3));
    float3 bg = lerp(_Accent, _Ink, step(0.54, w));
    float3 fg = lerp(_Paper, w > 0.54 ? _Accent : _Ink, Edge(f.x - 0.36));
    float3 c = lerp(bg, fg, f.y);
    return Print(lerp(_Paper, c, Edge(d - rad)));
}

float4 FragFilmstrip(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, 0.19 * Axis.x + 0.15);
    float col = round(q.x / 0.56);
    float signY = col == 0 ? 1 : -1;
    float phase = q.y * 1.65 + signY * (_Clock * 0.19 + _Decay * 0.49);
    float2 local = float2(q.x - col * 0.56, Saw(phase) / 1.65);
    float hole = Box(float2(abs(local.x) - 0.25, Saw(phase * 9) / 14.85), float2(0.014, 0.019));
    float3 bg = lerp(_Ink, _Paper, Edge(hole));
    float2 f = Portrait(local * 1.48 + float2(Anchor().x, 0));
    float3 photo = lerp(_Accent, Duotone(f.x), f.y);
    if (col == 0) photo = lerp(_Paper, Poster(f.x), f.y);
    return Print(lerp(bg, photo, Edge(Box(local, float2(0.216, 0.287)))));
}

float4 FragDiptych(float2 p : TEXCOORD0) : SV_Target
{
    float split = p.x + p.y * 0.35 + 0.17 * sin(_Clock) - 0.46 * _Decay;
    float2 a = Portrait(p + float2(0.4 + Anchor().x, 0));
    float2 b = Portrait((p - float2(0.43, 0)) * 0.45 + Anchor());
    float3 left = lerp(_Accent, lerp(_Paper, _Ink, Edge(a.x - 0.4)), a.y);
    float3 right = lerp(_Ink, lerp(_Paper, _Accent, Dots(p * 54, b.x)), b.y);
    return Print(lerp(left, right, Edge(-split)));
}

float4 FragPostage(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, Axis.y * 0.17 - 0.4 * _Decay) * (1 + _Decay);
    float2 r = float2(0.44, 0.39);
    float sheet = Box(q, r);
    float2 edge = float2(abs(q.x) - r.x, Saw(q.y * 18) / 18);
    float2 side = float2(Saw(q.x * 18) / 18, abs(q.y) - r.y);
    float holes = min(length(edge), length(side));
    float3 bg = lerp(_Ink, _Accent, Stripe(length(p + Axis * 0.45) * 7 - _Clock, 0.36));
    float2 f = Portrait(q + float2(Anchor().x, 0));
    float3 portrait = lerp(_Accent, Duotone(f.x), f.y);
    float3 card = lerp(_Paper, portrait, Edge(Box(q, r - 0.049)));
    return Print(lerp(bg, card, Edge(max(sheet, 0.016 - holes))));
}
