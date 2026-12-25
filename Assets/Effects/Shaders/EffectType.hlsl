#ifndef EXMOD_EFFECT_TYPE_INCLUDED
#define EXMOD_EFFECT_TYPE_INCLUDED

// Effects with block letters

// Rows of running text, counterchanged inside the silhouette
float4 FragWordWall(float4 position : SV_Position,
                    float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float2 x = Rotate(p, RandRange(0, -0.35, 0.35));
    float height = RandRange(1, 0.14, 0.28);
    float row = floor(x.y / height);
    float dir = frac(row / 2) < 0.25 ? 1 : -1;
    float size = height * 0.84;
    float period = 2.16 * size;

    x.x += dir * (_Beat.y * 0.12 + 1.5 * Hit(4)) + row * 0.31;
    float2 q = float2((frac(x.x / period) - 0.5) * period, x.y - (row + 0.5) * height) / size;
    float word = Fill(WordDistance(q, _Word.x) * size);

    float d = PersonDistance(p);
    float tone = PersonTone(p).x;
    float3 outside = lerp(Key0, Key1, word);
    float3 inside = lerp(Key2, Ink, Dots(p, 1.05 - tone, 0.015, 0.5));
    inside = lerp(inside, Paper, word * Above(tone, 0.45));
    return float4(lerp(lerp(outside, Ink, Fill(d - 0.007)), inside, Fill(d)), 1);
}

// The subject seen through a giant word
float4 FragWordWindow(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float angle = RandRange(0, -0.2, 0.2) + 0.03 * sin(_Beat.y * PI / 2) + RandSign(1) * 0.8 * Hit(5);
    float size = _Canvas.x * 0.49 * (1 + 3 * Hit(5));

    // At least 86% of the canvas height, also on a portrait screen
    float2 stretch = float2(1, max(1, 0.86 / (_Canvas.x * 0.49)));
    float2 q = Rotate(p, angle) / size / stretch;
    float word = Fill(WordDistance(q, _Word.x) * size);

    float d = PersonDistance(p);
    float mask = Fill(d);
    float tone = PersonTone(p).x;
    float3 inside = lerp(Key1, Paper, Stripes(p.x + p.y + _Beat.y * 0.06, 0.06, 0.18));
    inside = lerp(inside, Poster(tone, Ink, Key2, Paper), mask);
    float3 outside = lerp(Key0, Ink, max(mask * Dots(p, 0.75 - tone * 0.8, 0.014, 0.7), Stroke(d, 0.006)));
    return float4(lerp(outside, inside, word), 1);
}

// Text orbiting the head on concentric rings
float4 FragWordRings(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float2 x = p - _Focus.xy;
    float width = RandRange(0, 0.14, 0.22) * (1 + Hit(5));
    float r = length(x);
    float ring = floor(r / width);
    float size = width * 0.76;
    float middle = (ring + 0.5) * width;
    float count = max(1, floor(TAU * middle / (2.2 * size)));

    float dir = frac(ring / 2) < 0.25 ? 1 : -1;
    float a = -atan2(x.y, x.x) / TAU + dir * (_Beat.y * 0.03 + 0.6 * Hit(4));
    float2 q = float2((frac(a * count) - 0.5) * TAU * middle / count, r - middle) / size;
    float word = Fill(WordDistance(q, _Word.x + ring) * size);
    float3 color = lerp(KeyAt(ring), KeyAt(ring + 1), word);

    float d = PersonDistance(p);
    float dots = Dots(p, 1.1 - PersonTone(p).x, 0.014, 0.4);
    color = lerp(color, Ink, Fill(d - 0.012));
    return float4(lerp(color, lerp(Paper, Ink, dots), Fill(d)), 1);
}

// Stack of words behind the subject. The colors step through it on eighth notes.
float4 FragWordStack(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float size = _Canvas.x * 0.45;
    float gap = 0.17 * Rise(4.5);
    float lean = RandSign(0);
    float3 color = Key0;
    for (int i = 4; i >= 0; i--)
    {
        float2 q = p - float2(lean * 0.35, 1) * gap * (i - 1.2 + 0.15 * sin(_Beat.y * PI / 2));
        float d = WordDistance(q / size, _Word.x) * size;
        color = lerp(color, Ink, Fill(d - 0.008));
        color = lerp(color, i == 0 ? Paper : KeyAt(i + 1 - floor(_Beat.y * 2)), Fill(d));
    }

    float2 s = p + float2(lean * 0.9 * Hit(6), 0);
    float d = PersonDistance(s);
    float2 tone = PersonTone(s);
    color = lerp(color, Ink, Fill(d - 0.012));
    return float4(lerp(color, Poster(tone.x, Ink, Key1, Paper), Fill(d)), 1);
}

#endif
