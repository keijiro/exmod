// Modular display type. The em square runs from -0.5 to +0.5, with a
// 0.06 side bearing. Keep fields signed for outlines and inline cuts.
float LetterO(float2 p)
{
    float d = Box(p, float2(0.29, 0.35));
    float2 corner = max(abs(p) - float2(0.29, 0.35), 0);
    d = min(d, 0) + length(corner) - 0.15;
    return max(d, -Box(p, float2(0.153, 0.26)));
}

float LetterE(float2 p)
{
    p.y = abs(p.y);
    float slot = Box(p - float2(0.2, 0.19), float2(0.36, 0.074));
    return max(Box(p, float2(0.44, 0.5)), -slot);
}

float LetterX(float2 p)
{
    float2 q = abs(p);
    return max(q.y - 0.5, abs(q.x - q.y * 0.6) - 0.162);
}

float LetterM(float2 p)
{
    float2 q = float2(abs(p.x), p.y);
    float body = Box(p, float2(0.44, 0.5));
    float notch = q.y - 0.14 - 1.54 * q.x;
    float gap = min(0.186 - q.x, -0.34 + 1.58 * q.x - q.y);
    return max(body, max(notch, gap));
}

float LetterV(float2 p)
{
    float x = abs(p.x) - p.y * 0.22;
    return max(abs(p.y) - 0.5, abs(x - 0.192) - 0.139);
}

float MoveType(float2 p)
{
    p.x -= p.y * 0.13;
    float m = LetterM(p + float2(1.5, 0));
    float o = LetterO(p + float2(0.5, 0));
    float v = LetterV(p - float2(0.5, 0));
    float e = LetterE(p - float2(1.5, 0));
    return min(min(m, o), min(v, e));
}

float Eight(float2 p)
{
    p.y = abs(p.y);
    float d = Box(p - float2(0, 0.248), float2(0.356, 0.163));
    float b = abs(p.x) + abs(p.y - 0.248) - 0.591;
    float cut = Box(p - float2(0, 0.237), float2(0.145, 0.084));
    return max(max(d - 0.087, b), -cut);
}

float BeatType(float2 p)
{
    float one = Box(p + float2(1.14, 0), float2(0.157, 0.5));
    float flag = Box(p + float2(1.34, -0.38), float2(0.118, 0.12));
    float2 q = p + float2(0.37, 0);
    q.x *= sign(q.y);
    float slot = Box(q + float2(0.185, -0.19), float2(0.34, 0.071));
    float two = max(Box(q, float2(0.44, 0.5)), -slot);
    float zero = LetterO(p - float2(0.63, 0));
    return min(min(one, flag), min(two, zero));
}

float4 FragMove(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = p;
    q.x += 0.09 * sin(p.y * 9 + _Clock * 3) + Axis.x * 1.1 * _Decay;
    float row = round(q.y * 3);
    q.y -= row / 3;
    float d = MoveType(q / float2(0.421, 0.294));
    float type = Edge(d);
    float3 bg = lerp(_Ink, _Accent, row == 0 ? type : Edge(abs(d) - 0.024));
    float2 f = Portrait(p);
    float3 fg = lerp(_Paper, _Ink, type);
    return Print(lerp(bg, fg, f.y));
}

float4 FragDrumMachine(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = p / float2(0.588, 0.81);
    q.y += sin(round(q.x) * 2 + _Clock * 3) * (0.04 + 0.69 * _Decay);
    float d = min(Eight(float2(abs(q.x) - 1, q.y)), LetterO(q));
    float3 bg = lerp(_Ink, _Paper, Edge(d));
    float2 f = Portrait(p);
    float3 fg = lerp(_Accent, _Paper, Edge(0.57 - f.x));
    fg = lerp(fg, _Ink, Edge(abs(d) - 0.014));
    return Print(lerp(bg, fg, f.y));
}

float4 FragTempo(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, -0.18);
    q.x += Saw(q.y * 16) * _Decay * 0.25;
    float d = BeatType((q - float2(0.098, 0)) / float2(0.586, 0.61));
    float trail = Stripe(d * 14 + _Clock, 0.3) * Edge(d - 0.19 * Rise);
    float3 bg = lerp(_Accent, _Ink, max(trail, Edge(d)));
    float m = Mask(p + Axis * 0.24 * _Decay);
    return Print(lerp(bg, lerp(_Paper, _Accent, Edge(d)), m));
}

float4 FragCrossfade(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, _Decay * 1.6 + 0.09 * sin(_Clock * 4));
    float d = LetterX(q / float2(1.86, 1.14));
    float2 f = Portrait(p);
    float2 closeup = Portrait((p - Anchor()) * 0.49 + Anchor());
    float3 c = lerp(_Paper, _Ink, f.y);
    float dots = Dots(Turn(p, 0.71) * 59, closeup.x);
    float3 inside = lerp(_Accent, lerp(_Ink, _Paper, dots), closeup.y);
    c = lerp(c, inside, Edge(d));
    return Print(lerp(c, _Ink, Edge(abs(d) - 0.004)));
}

float4 FragExmod(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = p / float2(0.346, 0.52);
    q.y += sin(round(q.x) + _Clock * 2) * (0.105 + _Decay);
    float e = LetterE(q + float2(2, 0));
    float x = LetterX(q + float2(1, 0));
    float m = LetterM(q);
    float o = LetterO(q - float2(1, 0));
    float2 last = q - float2(2, 0);
    float d = min(LetterO(last), Box(last + float2(0.311, 0), float2(0.129, 0.5)));
    float logo = min(min(e, x), min(m, min(o, d)));
    float2 f = Portrait(p);
    float3 c = lerp(_Ink, Duotone(f.x), f.y);
    c = lerp(c, _Accent, Edge(logo) * (1 - f.y));
    return Print(lerp(c, _Paper, Edge(abs(logo) - 0.023)));
}

float4 FragMarquee(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, Axis.x * 0.23 + 0.31);
    float row = floor(q.y * 7);
    float dir = frac(row * 0.5) * 4 - 1;
    q.x += dir * (0.29 * _Clock + 0.62 * _Decay);
    float2 uv = float2(Saw(q.x * 1.16) * 4.14, frac(q.y * 7) * 1.16 - 0.58);
    float d = MoveType(uv);
    float3 bg = lerp(_Paper, _Accent, Edge(d));
    float2 f = Portrait(p);
    float3 fg = lerp(_Ink, _Paper, Stripe(p.y * 75 + _Clock, f.x * 0.75));
    return Print(lerp(bg, fg, f.y));
}

float4 FragKnockout(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = p / float2(0.369, 0.8);
    float2 f = Portrait(p);
    float3 c = lerp(_Ink, _Paper, f.y);
    [unroll] for (int i = -1; i <= 1; i++)
    {
        float2 offset = float2(i * (1.34 + _Decay), 0.11 * sin(i + _Clock * 3));
        float ring = LetterO(q - offset);
        float2 photo = Portrait((q - offset) * 0.58 + Anchor());
        float3 fill = lerp(_Accent, Duotone(photo.x), photo.y);
        c = lerp(c, fill, Edge(ring));
        c = lerp(c, _Accent, Edge(abs(ring) - 0.007));
    }
    return Print(c);
}

float4 FragExclaim(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, 0.14 * sin(_Clock * 3) + 0.15);
    q.x += Axis.x * 0.63;
    q.y *= 1 + _Decay * 2;
    float stroke = Box(q - float2(0, 0.138), float2(0.119 + 0.12 * q.y, 0.308));
    float mark = min(stroke, length(q + float2(0, 0.321)) - 0.119);
    float3 bg = lerp(_Paper, _Ink, Edge(mark));
    float2 f = Portrait(p);
    float3 fg = lerp(_Ink, _Accent, Edge(0.28 - f.x));
    return Print(lerp(bg, lerp(fg, _Paper, Edge(mark)), f.y));
}
