#ifndef EXMOD_EFFECT_CUTOUT_INCLUDED
#define EXMOD_EFFECT_CUTOUT_INCLUDED

// Effects that cut the picture into pieces and put them back together

// Cuts the canvas into parallel strips and slides each one along its length.
float2 SliceOffset(float2 p, float angle, float density, float amount, int salt)
{
    float2 dir = Direction(angle);
    float id = floor(dot(p, float2(-dir.y, dir.x)) * density + 0.5);
    float slide = CellRand(float2(id, salt), 0) * 2 - 1;
    slide = (slide < 0 ? -1 : 1) * lerp(0.3, 1, abs(slide));
    return dir * slide * amount;
}

// Flat silhouette and a block letter word, sliced along different axes
float4 FragSliceWord(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float angle = Rand(0) * PI;
    float angle2 = angle + PI * RandRange(1, 0.3, 0.7);

    // The steady motion is a sway of the whole word. Given to the slices, it kept the
    // cuts visible after they came together, which looked like an error.
    float size = _Canvas.x * (0.46 + 0.02 * _Beat.x);
    float2 q = p + SliceOffset(p, angle2, RandRange(2, 5, 9), 0.9 * Hit(4.5), 1);
    q = Rotate(q, 0.03 * sin(_Beat.y * PI / 4));
    float3 color = lerp(Key0, Key2, Fill(WordDistance(q / size, _Word.x) * size));

    q = p + SliceOffset(p, angle, RandRange(3, 7, 14), 0.6 * Hit(5), 2);
    color = lerp(color, Key1, Fill(PersonDistance(q)));
    return float4(color, 1);
}

// Tiles that slide in from the neighboring parts of the picture
float4 FragTileShuffle(float4 position : SV_Position,
                       float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float size = 1 / RandInt(0, 3, 6);
    float2 cell = floor((p + 0.5) / size);
    float2 local = p + 0.5 - (cell + 0.5) * size;

    float hit = HitDelayed(6, CellRand(cell, 0) * 0.12);
    float2 slide = CellRand(cell, 1) < 0.5 ? float2(1, 0) : float2(0, 1);
    slide *= (CellRand(cell, 2) < 0.5 ? -1 : 1) * size * (1 + floor(CellRand(cell, 3) * 3));
    float2 q = p + slide * hit;

    float d = PersonDistance(q);
    float tone = PersonTone(q).x;

    // A few tiles take another coloring on every eighth note. The wrap keeps the index
    // within the limit of CellRand.
    float style = CellRand(cell, 8 + (int)fmod(floor(_Beat.y * 2), 32));
    float3 color = lerp(Key0, Poster(tone, Ink, Key1, Paper), Fill(d));
    if (style > 0.7) color = lerp(Key2, Poster(tone, Ink, Key0, Paper), Fill(d));
    if (style > 0.88) color = lerp(Ink, Poster(tone, Key1, Key1, Key2), Fill(d));

    float tile = SdBox(local, size * (0.492 - 0.16 * hit) - 0.012) - 0.012;
    return float4(lerp(Ink, color, Fill(tile)), 1);
}

// Broken glass that heals
float4 FragShards(float4 position : SV_Position,
                  float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float size = RandRange(0, 0.2, 0.34);
    float2 x = p / size;
    float2 base = floor(x);

    float2 cell = 0, center = 0;
    float nearest = 8;
    for (uint i = 0; i < 9; i++)
    {
        float2 c = base + float2(i % 3, i / 3) - 1;
        float2 s = c + float2(CellRand(c, 0), CellRand(c, 1));
        float d = dot(s - x, s - x);
        if (d < nearest) { nearest = d; cell = c; center = s; }
    }

    // Exact distance to the border of the cell. The difference between the two nearest
    // points is cheaper, but it makes the width of the cracks uneven.
    float edge = 8;
    for (uint j = 0; j < 25; j++)
    {
        float2 c = cell + float2(j % 5, j / 5) - 2;
        if (all(c == cell)) continue;
        float2 s = c + float2(CellRand(c, 0), CellRand(c, 1));
        edge = min(edge, dot((center + s) / 2 - x, normalize(s - center)));
    }

    float hit = Hit(4.5);
    float2 q = Rotate(p - center * size, (CellRand(cell, 2) - 0.5) * (4 * hit + 0.05 * sin(_Beat.y * PI)));
    q += center * size + Direction(CellRand(cell, 3) * TAU) * 0.4 * hit;

    float tone = PersonTone(q).x;
    float mask = Fill(PersonDistance(q));
    float style = CellRand(cell, 4);
    float3 color = style < 0.5 ? lerp(Key0, Poster(tone, Ink, Key1, Paper), mask) :
                   style < 0.8 ? lerp(Key1, Poster(tone, Ink, Key0, Paper), mask) :
                                 lerp(Key2, lerp(Paper, Ink, Dots(q, 1.1 - tone, 0.016, 0.7)), mask);
    return float4(lerp(Paper, color, Fill((0.012 + 0.12 * hit) * 0.5 - edge * size)), 1);
}

// Concentric rings that turn into place like a combination lock
float4 FragDialRings(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord) - _Focus.xy;
    float width = RandRange(0, 0.07, 0.13);
    float r = length(p);
    float ring = floor(r / width);
    float turn = (CellRand(float2(ring, 0), 0) * 2 - 1) * PI * Hit(4.5);
    turn += 0.04 * sin(_Beat.y * PI / 2 + ring);
    float2 q = Rotate(p, turn);

    // Pie slices that turn with the rings
    float slices = 2 * RandInt(1, 4, 8);
    float a = atan2(q.y, q.x) / TAU + _Beat.y * 0.01 * (fmod(ring, 2) * 2 - 1);
    float arc = TAU * r / slices;
    float pie = saturate((0.25 - abs(frac(a * slices) - 0.5)) * arc / _Canvas.y + 0.5);
    float3 color = lerp(Key0, Key1, pie);

    q += _Focus.xy;
    float dots = Dots(q, 0.95 - PersonTone(q).x, 0.016, 0.2);
    color = lerp(color, lerp(Key2, Ink, dots), Fill(PersonDistance(q)));

    float gap = min(r - ring * width, (ring + 1) * width - r);
    return float4(lerp(color, Ink, Fill(gap - 0.0015 - 0.02 * Hit(6)) * (r > width / 2)), 1);
}

// Blinds that pass each other with counterchanged colors
float4 FragShutters(float4 position : SV_Position,
                    float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float angle = RandInt(0, 0, 3) * PI / 4;
    float2 dir = Direction(angle);
    float width = 1 / RandInt(1, 5, 11);
    float id = floor(dot(p, float2(-dir.y, dir.x)) / width + _Beat.y * 0.25);
    bool odd = frac(id / 2) > 0.25;

    float2 q = p + dir * (odd ? 1 : -1) * (1.1 * Hit(5) + 0.01);
    float mask = Fill(PersonDistance(q));
    float2 tone = PersonTone(q);
    float3 color = odd ? lerp(Key0, Poster(tone.x, Ink, Key1, Paper), mask) :
                         lerp(Key1, Poster(tone.x, Ink, Key0, Key2), mask);
    return float4(color, 1);
}

// Hexagonal panels flipping over in a wave
float4 FragHexFlip(float4 position : SV_Position,
                   float2 texCoord : TEXCOORD0) : SV_Target
{
    const float2 s = float2(1, 1.7320508);
    float2 p = ToCanvas(texCoord);
    float size = RandRange(0, 0.12, 0.22);
    float2 x = p / size;
    float2 a = floor(x / s) + 0.5;
    float2 b = floor((x - float2(0.5, 1)) / s) + 1;
    float2 pa = x - a * s;
    float2 pb = x - b * s;
    bool first = dot(pa, pa) < dot(pb, pb);
    float2 cell = round((first ? a : b) * 2);
    float2 local = first ? pa : pb;
    float2 center = p - local * size;

    float far = length(center - _Focus.xy);
    float flip = HitDelayed(6, far * 0.28) * PI;
    float turn = max(abs(cos(flip)), 0.02);
    float2 q = abs(float2(local.x / turn, local.y));
    float hex = max(dot(q, s / 2), q.x) - 0.47 + 0.03 * sin(_Beat.y * PI - far * 7);

    float2 source = center + float2(local.x / turn, local.y) * size;
    float mask = Fill(PersonDistance(source));
    float tone = PersonTone(source).x;
    float3 back = Key0 * (CellRand(cell, 0) < 0.5 ? 1 : 0.8);
    float3 front = lerp(back, Poster(tone, Ink, Key1, Paper), mask);
    float3 color = cos(flip) > 0 ? front : Key2;
    return float4(lerp(Ink, color, Fill(hex * size * turn)), 1);
}

// Two treatments of the subject on both sides of a sweeping line
float4 FragSplitScreen(float4 position : SV_Position,
                       float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float angle = RandRange(0, -0.6, 0.6) + (Rand(1) < 0.5 ? 0 : PI) + _Beat.y * 0.05;
    float split = dot(p, Direction(angle)) + 1.3 * Hit(5);

    float dots = Dots(p, 1.1 - PersonTone(p).x, 0.013, 0.6);
    float3 left = lerp(Key0, lerp(Paper, Ink, dots), Fill(PersonDistance(p)));

    const float scale = 1.6;
    float2 q = _Focus.xy + (p - _Focus.xy) / scale;
    float3 right = lerp(Key1, Paper, Stripes(p.y + _Beat.y * 0.05, 0.05, 0.12));
    right = lerp(right, Poster(PersonTone(q).x, Ink, Key2, Paper), Fill(PersonDistance(q) * scale));

    float3 color = lerp(left, right, Fill(-split));
    return float4(lerp(color, Ink, Stroke(split, 0.018)), 1);
}

#endif
