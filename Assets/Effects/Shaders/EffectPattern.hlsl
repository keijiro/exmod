#ifndef EXMOD_EFFECT_PATTERN_INCLUDED
#define EXMOD_EFFECT_PATTERN_INCLUDED

// Effects that play with geometric patterns behind and across the subject

// Turning sun rays with a sticker that pops up
float4 FragSunburst(float4 position : SV_Position,
                    float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float2 q = p - _Focus.xy;
    float count = RandInt(0, 8, 16);
    float a = atan2(q.y, q.x) / TAU + RandSign(1) * (_Beat.y * 0.02 + 0.25 * Hit(4));
    float duty = 0.5 * Rise(5);
    float arc = TAU * length(q) / count;
    float ray = saturate((duty / 2 - abs(frac(a * count) - 0.5)) * arc / _Canvas.y + 0.5);
    float3 color = lerp(Key0, Key1, ray);

    float scale = 1 - 0.45 * Hit(8);
    float2 s = _Focus.xy + q / scale;
    float d = PersonDistance(s) * scale;
    color = lerp(color, Ink, Fill(PersonDistance(s - float2(0.025, -0.025)) * scale - 0.02));
    color = lerp(color, Paper, Fill(d - 0.02));
    color = lerp(color, Poster(PersonTone(s).x, Ink, Key2, Paper), Fill(d));
    return float4(color, 1);
}

// Pop art grid with a different coloring in each cell
float4 FragPopGrid(float4 position : SV_Position,
                   float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float rows = RandInt(0, 2, 3);
    float columns = max(1, round(rows * _Canvas.x / RandRange(1, 0.8, 1.5)));
    float2 size = float2(_Canvas.x / columns, 1 / rows);
    float2 cell = floor(texCoord * float2(columns, rows));
    float2 local = p - ((cell + 0.5) * size - float2(_Canvas.x, 1) / 2);

    // The cells open from 40% of their size. Starting from nothing made the first
    // frames almost black.
    float open = 1 - 0.6 * HitDelayed(8, (cell.x + cell.y) * 0.03);
    float2 q = local * rows * lerp(1.7, 0.95, open);
    q.x *= fmod(cell.x + cell.y, 2) < 0.5 ? 1 : -1;
    q.x += _Focus.x * 0.7;
    q += 0.02 * Direction(_Beat.y * PI + cell.x + cell.y * 2);

    // Colors rotate along the grid on every beat.
    float index = cell.x + cell.y * 2 + floor(_Beat.y);
    float mask = Fill(PersonDistance(q) / rows);
    float tone = PersonTone(q).x;
    float3 back = KeyAt(index);
    float3 figure = Poster(tone, Ink, KeyAt(index + 1), Paper);
    if (fmod(cell.x + cell.y, 3) > 1.5)
        figure = lerp(KeyAt(index + 2), Ink, Dots(local, 1.05 - tone, 0.0125, 0.6));
    float frame = SdBox(local, size * 0.5 * open);
    return float4(lerp(Ink, lerp(back, figure, mask), Fill(frame + 0.004)), 1);
}

// Big dots pulsing in waves from the head
float4 FragBubbleWave(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float pitch = RandRange(0, 0.07, 0.13);
    float2 x = Rotate(p, PI / 4) / pitch;
    float2 cell = floor(x) + 0.5;
    float2 local = (x - cell) * pitch;
    float far = length(Rotate(cell * pitch, -PI / 4) - _Focus.xy);

    float grow = 1 - HitDelayed(6, far * 0.3);
    float wave = 0.5 + 0.5 * sin(_Beat.y * PI - far * 9);
    float3 color = lerp(Key0, Key1, Fill(length(local) - pitch * lerp(0.2, 0.62, wave) * grow));
    color = lerp(color, Key0, Fill(length(local) - pitch * lerp(-0.1, 0.3, wave) * grow));

    float d = PersonDistance(p);
    float2 tone = PersonTone(p);
    float3 figure = lerp(Key2, Ink, max(Above(-tone.x, -0.3), Lines(tone.y)));
    figure = lerp(figure, Paper, Above(tone.x, 0.74));
    color = lerp(color, Ink, Fill(d - 0.009));
    return float4(lerp(color, figure, Fill(d)), 1);
}

// Checkerboard counterchanged with the silhouette
float4 FragCheckerSwap(float4 position : SV_Position,
                       float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float pitch = RandRange(0, 0.13, 0.24) * (1 + 2 * Hit(5));
    float angle = RandRange(1, -0.5, 0.5) + RandSign(2) * (1.5 * Hit(5) + _Beat.y * 0.05);
    float2 x = Rotate(p, angle) / pitch + _Beat.y * 0.1;
    float2 edge = (0.5 - abs(frac(x) - 0.5)) * pitch / _Canvas.y;
    float2 side = saturate(edge + 0.5);
    bool2 odd = frac(x / 2) >= 0.5;
    float2 v = lerp(1 - side, side, odd);
    float checker = v.x * (1 - v.y) + v.y * (1 - v.x);

    float d = PersonDistance(p);
    float mask = Fill(d);
    float swap = checker * (1 - mask) + mask * (1 - checker);
    float3 color = lerp(Key0, Key1, swap);
    float2 tone = PersonTone(p);
    float shade = max(Above(-tone.x, -0.38), Lines(tone.y));
    color = lerp(color, Ink, shade * mask);
    return float4(lerp(color, Ink, Stroke(d, 0.006)), 1);
}

// Spotlight disc with ripples
float4 FragSpotBurst(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float r = length(p - _Focus.xy * 0.6);
    float radius = 0.4 * Rise(6);

    float3 color = Key0;
    for (int i = 3; i >= 0; i--)
    {
        float x = (i + frac(_Beat.y)) / 4;
        color = lerp(color, Key2, Stroke(r - radius - x * 1.1 * Rise(3), 0.05 * (1 - x)));
    }
    float disc = Fill(r - radius);
    color = lerp(color, Key1, disc);

    float d = PersonDistance(p);
    float tone = PersonTone(p).x;
    float3 inside = Poster(tone, Ink, Key2, Paper);
    float3 outside = lerp(Paper, Ink, Dots(p, 1.1 - tone, 0.016, 0.3));
    color = lerp(color, lerp(outside, inside, disc), Fill(d));
    return float4(color, 1);
}

// Stripes and the subject floating on the same wave
float4 FragWavePool(float4 position : SV_Position,
                    float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float angle = RandRange(0, -0.7, 0.7);
    float2 x = Rotate(p, angle);
    float freq = RandRange(1, 7, 13);
    float wave = sin(x.x * freq + _Beat.y * PI / 2);
    float pitch = RandRange(2, 0.09, 0.17);
    float y = x.y + wave * (0.03 + 0.12 * Hit(4)) - _Beat.y * pitch / 4;
    float3 color = KeyBands(y / pitch, pitch * 0.8);

    float2 q = p;
    q.y += wave * 0.14 * Hit(4.5);
    q.x += cos(p.y * freq + _Beat.y * PI / 2) * (0.2 * Hit(4.5) + 0.005);
    float d = PersonDistance(q);
    float3 figure = Poster(PersonTone(q).x, Ink, Ink, Paper);
    figure = lerp(figure, Ink, Dots(q, 1.2 - PersonTone(q).x, 0.016, 0.8));
    color = lerp(color, Paper, Fill(d - 0.016));
    return float4(lerp(color, figure, Fill(d)), 1);
}

// Whirlpool that unwinds
float4 FragTwirl(float4 position : SV_Position,
                 float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float2 q = p - _Focus.xy;
    float r = length(q);
    float spin = RandSign(0);
    float arms = RandInt(1, 3, 6);

    float curl = 2.4 * (1 + 1.5 * Hit(4));
    float x = arms * 2 * (atan2(q.y, q.x) / TAU + spin * (log(r + 0.05) * curl / TAU - _Beat.y * 0.06));
    float slope = arms * 2 / TAU * sqrt(1 + curl * curl) / max(r, 0.01);
    float edge = abs(frac(x) - 0.5);
    float arm = saturate((edge - 0.25) / (slope * _Canvas.y) + 0.5);
    float3 color = lerp(Key0, Key1, arm);

    float2 s = _Focus.xy + Rotate(q, spin * 5 * Hit(4.5) * exp(-r * 2.2));
    float d = PersonDistance(s);
    color = lerp(color, Ink, Fill(d - 0.01));
    color = lerp(color, Poster(PersonTone(s).x, Ink, Key2, Paper), Fill(d));
    return float4(color, 1);
}

// Sticker on a drifting pattern of small shapes
float4 FragConfetti(float4 position : SV_Position,
                    float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float pitch = RandRange(0, 0.14, 0.22);
    float2 x = (Rotate(p, 0.3) + _Beat.y * float2(0.02, 0.035)) / pitch;
    float2 cell = floor(x);
    float2 local = (x - cell - 0.5) * pitch;
    local -= (float2(CellRand(cell, 0), CellRand(cell, 1)) - 0.5) * pitch * 0.25;
    local = Rotate(local, CellRand(cell, 2) * TAU + _Beat.y * 0.5 + 4 * Hit(4));

    float r = pitch * lerp(0.22, 0.36, CellRand(cell, 3)) * (1 - HitDelayed(7, CellRand(cell, 4) * 0.2));
    float shape = floor(CellRand(cell, 5) * 5);
    float d = shape < 1 ? length(local) - r :
              shape < 2 ? SdCross(local, r) :
              shape < 3 ? SdTriangle(local, r) :
              shape < 4 ? abs(length(local) - r * 0.75) - r * 0.22 :
                          SdBox(local, float2(r, r * 0.28));
    float3 paint = CellRand(cell, 6) < 0.4 ? Key1 : CellRand(cell, 6) < 0.8 ? Key2 : Paper;
    float3 color = lerp(Key0, paint, Fill(d));

    float hit = Hit(6);
    float2 s = Rotate(p, RandSign(1) * (0.7 * hit + 0.02 * sin(_Beat.y * PI))) / (1 - 0.4 * hit);
    float outline = PersonDistance(s);
    color = lerp(color, Ink, Fill(PersonDistance(s + float2(-0.028, 0.028)) - 0.018));
    color = lerp(color, Paper, Fill(outline - 0.018));
    float2 tone = PersonTone(s);
    float3 figure = lerp(Paper, Ink, Dots(p, 1.1 - tone.x, 0.013, 0.5));
    return float4(lerp(color, figure, Fill(outline)), 1);
}

// Stepped gradients that run against each other
float4 FragGradientSteps(float4 position : SV_Position,
                         float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float2 dir = Direction(Rand(0) * TAU);
    float steps = RandInt(1, 7, 12);

    float x = dot(p, dir) * 0.8 - _Beat.y * 0.08 - 1.5 * Hit(4);
    float level = abs(frac((floor(x * steps) + 0.5) / steps) * 2 - 1);
    float3 color = VividMix(Key0, Key1, level);

    float d = PersonDistance(p);
    float2 tone = PersonTone(p);
    float glow = saturate(0.5 - dot(p, dir) * 0.9 + 0.25 * sin(_Beat.y * PI / 2));
    float3 figure = lerp(Key2, Paper, glow);
    figure = lerp(figure, Ink, max(Above(-tone.x, -0.36), Lines(tone.y)));
    color = lerp(color, Ink, Fill(PersonDistance(p + dir * 0.05 * Rise(5))));
    return float4(lerp(color, figure, Fill(d)), 1);
}

// Film strips running in opposite directions
float4 FragFilmStrips(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    p = Rotate(p, RandRange(0, -0.25, 0.25));
    float height = 1 / RandRange(1, 1.7, 3);
    float row = floor(p.y / height + 0.5);
    float dir = frac(row / 2) < 0.25 ? 1 : -1;

    float width = height * 1.1;
    float x = p.x + dir * (_Beat.y * 0.12 + 1.8 * Hit(4)) + row * 0.37;
    float column = floor(x / width);
    float2 local = float2(x - (column + 0.5) * width, p.y - row * height);

    float2 q = local / height * 0.95 + float2(_Focus.x, _Focus.y * 0.5);
    float index = column + row * 2;
    float tone = PersonTone(q).x;
    float3 back = KeyAt(index);
    float3 figure = frac(index / 2) < 0.25 ?
        lerp(Paper, Ink, Dots(local, 1.1 - tone, 0.0125, 0.5)) :
        Poster(tone, Ink, KeyAt(index + 1), Paper);
    float3 color = lerp(back, figure, Fill(PersonDistance(q) * height));
    float frame = SdBox(local, float2(width, height) / 2 - 0.018) - 0.01;
    return float4(lerp(Ink, color, Fill(frame)), 1);
}

#endif
