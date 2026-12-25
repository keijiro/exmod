#ifndef EXMOD_EFFECT_PRINT_INCLUDED
#define EXMOD_EFFECT_PRINT_INCLUDED

// Effects that imitate printing and engraving techniques

// The whole canvas is made of lines, and the subject modulates their weight.
float4 FragEngraving(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float pitch = RandRange(0, 0.016, 0.026);
    float angle = RandRange(1, -0.8, 0.8) + RandSign(2) * 1.2 * Hit(5);
    float d = PersonDistance(p);
    float tone = PersonTone(p).x;
    float mask = Fill(d);

    // The lines bulge over the subject like on a banknote.
    float y = Rotate(p, angle).y + _Beat.y * pitch * 0.5;
    y += saturate(-d * 12) * (0.02 + 0.03 * tone);
    float outside = Stripes(y, pitch * 2, 0.5 * Rise(4));
    float inside = Stripes(y, pitch, lerp(1.0, 0.06, saturate(tone * 1.1)));
    float3 color = lerp(Key0, Key1, outside);
    color = lerp(color, lerp(lerp(Key2, Paper, 0.6), Ink, inside), mask);
    return float4(color, 1);
}

// A single spiral line around the head
float4 FragSpiralEngraving(float4 position : SV_Position,
                           float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float2 q = p - _Focus.xy;
    float pitch = RandRange(0, 0.02, 0.028) * (1 + 5 * Hit(5));
    float x = length(q) + RandSign(1) * atan2(q.y, q.x) / TAU * pitch - _Beat.y * pitch * 0.5;

    float mask = Fill(PersonDistance(p));
    float tone = PersonTone(p).x;
    float3 color = lerp(Key0, Key1, Stripes(x, pitch, 0.22));
    float3 figure = lerp(Paper, Ink, Stripes(x, pitch, lerp(1.0, 0.05, tone)));
    return float4(lerp(color, figure, mask), 1);
}

// Color plates that miss the line work
float4 FragMisprint(float4 position : SV_Position,
                    float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float angle = Rand(0) * TAU + _Beat.y * PI / 8;
    float2 shift = Direction(angle) * (0.022 + 0.5 * Hit(5));
    float2 shift2 = Direction(angle + 2.2) * (0.016 + 0.4 * Hit(4));

    float3 color = Key0;
    float bars = Stripes(p.x + p.y * 0.5 - _Beat.y * 0.04, 0.3, 0.5);
    color = lerp(color, lerp(Key0, Paper, 0.22), bars);
    color = lerp(color, Paper, Fill(PersonDistance(p + shift)));
    float2 q = p + shift2;
    float shadow = Dots(q, 1.15 - PersonTone(q).x * 1.3, 0.017, 0.5);
    color = lerp(color, Key1, Fill(PersonDistance(q)) * shadow);

    float d = PersonDistance(p);
    float lines = max(Lines(PersonTone(p).y) * Fill(d), Stroke(d, 0.007));
    return float4(lerp(color, Ink, lines), 1);
}

// Three overprinted halftone plates
float4 FragTriadPrint(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float spread = 0.45 * Hit(4.5) + 0.007;
    float spin = Rand(0) * TAU + _Beat.y * PI / 8;

    // A soft gradient of the first plate fills the background.
    float wash = saturate(dot(p, Direction(spin * 0.5)) * 0.7 + 0.25);
    float3 color = Paper * lerp(1, Key0, Dots(p, wash, 0.03, 0.26));
    for (int i = 0; i < 3; i++)
    {
        float2 q = p + Direction(spin + i * TAU / 3) * spread;
        float ink = 1.35 - 0.35 * i - PersonTone(q).x * 1.15;
        float plate = Dots(q, ink, 0.0125, 0.26 + i * PI / 6);
        color *= lerp(1, KeyAt(i + 1) * 0.96 + 0.03, plate * Fill(PersonDistance(q)));
    }
    return float4(color, 1);
}

// Mosaic of cells that shrink from a coarse grid to a fine one
float4 FragMosaic(float4 position : SV_Position,
                  float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float pitch = RandRange(0, 0.024, 0.034) * (1 + 6 * Hit(5));
    float tilt = Rand(1) < 0.5 ? 0 : PI / 4;
    float2 x = Rotate(p, tilt) / pitch;
    float2 cell = floor(x) + 0.5;
    float2 local = (x - cell) * pitch;
    float2 center = Rotate(cell * pitch, -tilt);

    float inside = PersonDistance(center) < 0;
    float tone = PersonTone(center).x;
    float wave = sin(_Beat.y * PI - length(center - _Focus.xy) * 14);
    float size = inside ? lerp(0.55, 1.0, tone) : 0.3 + 0.16 * wave;
    float3 paint = tone < 0.34 ? Key1 : tone < 0.66 ? Key2 : Paper;
    if (!inside) paint = Key1;

    float shape = RandInt(2, 0, 2);
    float r = size * pitch / 2;
    float d = shape == 0 ? length(local) - r :
              shape == 1 ? SdBox(local, r * 0.92) :
                           dot(abs(local), 1) - r * 1.1;
    return float4(lerp(inside ? Ink : Key0, paint, Fill(d)), 1);
}

// Halftone gradients that flood the canvas
float4 FragHalftoneFlood(float4 position : SV_Position,
                         float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float angle = Rand(0) * TAU + _Beat.y * 0.1;
    float ramp = dot(p, Direction(angle)) * 0.8 + 0.5;
    float pitch = RandRange(1, 0.045, 0.08);
    float3 color = lerp(Key0, Key1, Dots(p, ramp + 1.4 * Hit(4.5) - 0.05, pitch, 0.78));

    float d = PersonDistance(p);
    float2 tone = PersonTone(p);
    float3 figure = lerp(Key2, Paper, saturate(p.y * 1.2 + 0.4 + 0.15 * sin(_Beat.y * PI / 2)));
    figure = lerp(figure, Ink, Above(-tone.x, -0.34));
    figure = lerp(figure, Ink, Lines(tone.y));
    color = lerp(color, Ink, Fill(d - 0.01));
    return float4(lerp(color, figure, Fill(d)), 1);
}

// Pen hatching that gets denser with darkness
float4 FragCrossHatch(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float d = PersonDistance(p);
    float2 tone = PersonTone(p);

    // The strokes wobble slightly in steps, like a hand-drawn animation.
    float jitter = floor(_Beat.y * 4);
    float2 q = p + 0.0025 * float2(sin(p.y * 40 + jitter * 2), sin(p.x * 37 + jitter * 3));
    float ink = 0;
    for (uint i = 0; i < 4; i++)
    {
        float level = 0.8 - 0.19 * i - 0.9 * Hit(3.5);
        float a = 0.8 + i * PI / 4 * (i % 2 ? 1 : -1);
        ink = max(ink, Above(-tone.x, -level) * LineScreen(q, 0.34, 0.0135, a));
    }
    ink = max(ink, Lines(tone.y));

    float2 c = float2(0.25 * RandSign(0), 0.05);
    float disc = length(p - c - 0.03 * Direction(_Beat.y * PI / 2)) - 0.42 * Rise(6);
    float3 color = lerp(Key0, Key1, Fill(disc));
    color = lerp(color, Key2, Fill(PersonDistance(p + float2(0.03, 0.02))));
    color = lerp(color, lerp(Paper, Ink, ink), Fill(d));
    return float4(lerp(color, Ink, Stroke(d, 0.008)), 1);
}

#endif
