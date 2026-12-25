float4 FragVinyl(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, 0.7 * _Clock + 0.85 * _Decay);
    float r = length(q);
    float angle = atan2(q.y, q.x);
    float glint = pow(abs(cos(angle)), 6);
    float groove = Stripe(r * 135, 0.22);
    float3 record = lerp(_Ink, _Paper, glint * 0.19 + groove * 0.075);
    record = lerp(record, _Accent, Edge(r - 0.18));
    float3 c = lerp(_Accent, record, Edge(r - 0.472 + 0.23 * _Decay));
    float2 f = Portrait(p);
    float3 fg = lerp(_Paper, _Ink, Dots(Turn(p, 0.3) * 69, 1 - f.x));
    c = lerp(c, fg, f.y);
    c = lerp(c, record, Edge(r - 0.18));
    c = lerp(c, _Paper, Edge(abs(r - 0.164) - 0.003));
    return Print(lerp(c, _Ink, Edge(r - 0.023)));
}

float4 FragBolt(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = p;
    q.x -= 0.7 * q.y + 0.08 * sin(_Clock * 2);
    q.x += sign(q.y) * 0.13;
    float d = abs(q.x) - 0.27 + abs(q.y) * 0.39 - 0.32 * _Decay;
    float3 bg = lerp(_Ink, _Accent, Edge(d - 0.034));
    bg = lerp(bg, _Paper, Edge(d));
    float2 f = Portrait(p + float2(sign(q.y), 0) * (0.25 * _Decay + 0.042));
    float3 fg = lerp(_Accent, _Paper, Edge(0.48 - f.x));
    return Print(lerp(bg, lerp(fg, _Ink, Edge(d)), f.y));
}

float4 FragDaisy(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = p - Axis * 0.31;
    float a = atan2(q.y, q.x) / Tau + _Clock * 0.053 + _Decay * 0.17;
    float t = Saw(a * 12) * Tau / 12;
    float2 local = float2(cos(t), sin(t)) * length(q);
    local.x -= 0.307;
    float d = length(local / float2(0.23, 0.082)) - Rise;
    float3 c = lerp(_Ink, _Paper, Edge(d));
    c = lerp(c, _Accent, Edge(length(q) - 0.147));
    float2 f = Portrait(p);
    float3 front = lerp(_Accent, _Ink, Edge(f.x - 0.22));
    return Print(lerp(c, front, f.y));
}

float4 FragTraffic(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, Axis.x * 0.38);
    float shift = _Clock * 0.39 + _Decay * 0.83;
    float chevron = Stripe((q.x + 0.58 * abs(q.y) - shift) * 2.8, 0.5);
    float3 bg = lerp(_Paper, _Accent, chevron);
    float2 f = Portrait(p);
    float3 fg = lerp(_Ink, _Paper, Edge(0.58 - f.x) * (1 - chevron));
    return Print(lerp(bg, fg, f.y));
}

float4 FragRip(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Project(p, Axis);
    float t = q.y * 5 + _Clock * 0.25;
    float rough = 0;
    float amp = 0.05;
    [unroll] for (int i = 0; i < 6; i++)
    {
        rough += amp * lerp(Hash(floor(t)), Hash(floor(t) + 1), frac(t));
        amp *= 0.62;
        t *= 2.29;
    }
    float d = abs(q.x) - 0.13 - 0.44 * _Decay - rough;
    float2 f = Portrait(p);
    float3 c = lerp(_Accent, Poster(f.x), f.y);
    float2 closeup = Portrait(Anchor() + (p - Anchor()) * 0.49);
    float3 mono = lerp(_Ink, Duotone(closeup.x), closeup.y);
    c = lerp(c, _Paper, Edge(d - 0.016));
    return Print(lerp(c, mono, Edge(d)));
}

float4 FragFans(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = p + float2(0, 0.52);
    float a = atan2(q.y, q.x) / Tau;
    float angle = a * 24 + _Clock * 0.46;
    float blade = frac(angle);
    float r = 0.8 + 0.22 * sin(floor(angle) * 4 + _Clock) - _Decay * 0.5;
    float3 fan = lerp(_Accent, _Paper, blade);
    float3 bg = lerp(_Ink, fan, Edge(length(q) - r));
    float2 f = Portrait(p + float2(0, blade - 0.5) * 0.47 * _Decay);
    return Print(lerp(bg, lerp(_Ink, _Paper, Edge(0.46 - f.x)), f.y));
}

float4 FragSpeed(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Project(p, Axis);
    float row = floor(q.y * 136);
    float t = Hash(row);
    float duty = 0.16 + 0.14 * Hash(row + 3);
    float phase = q.x + _Clock * (0.25 + t) + _Decay + 9 * t;
    float speed = Stripe(phase, duty);
    float3 bg = lerp(_Ink, _Paper, speed * step(t, 0.4));
    float2 f = Portrait(p + Axis * t * t * (0.54 * _Decay + 0.041));
    float3 fg = lerp(_Accent, _Paper, Edge(0.56 - f.x));
    return Print(lerp(bg, fg, f.y));
}

float4 FragWoven(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, 0.72 + _Decay * 0.6);
    float2 uv = q * 8 + _Clock * float2(0.22, -0.14);
    float checker = frac((floor(uv.x) + floor(uv.y)) * 0.5) * 2;
    float crossbar = lerp(frac(uv.x), frac(uv.y), checker);
    float shade = smoothstep(0, 0.24, min(crossbar, 1 - crossbar));
    float2 f = Portrait(p + Axis * (checker - 0.5) * _Decay * 0.31);
    float3 bg = lerp(_Accent, _Paper, checker);
    float3 fg = lerp(_Ink, _Paper, Edge(0.62 - f.x));
    float3 c = lerp(bg, fg, f.y);
    return Print(lerp(_Ink, c, 0.47 + 0.53 * shade));
}
