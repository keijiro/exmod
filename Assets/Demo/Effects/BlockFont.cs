using System;
using System.Globalization;
using UnityEngine;

namespace Rvm.Demo {

// A geometric block typeface defined by stroke segments, which the shaders draw
// as thick lines, so words stay sharp at any size and can be cut and warped.
internal static class BlockFont
{
    internal const int MaxStrokes = 64;
    internal const int MaxLetters = 8;

    // Glyphs are drawn on a grid 4 units wide (I and ! are 0 wide) and 6 tall,
    // with a stroke of this half width around each segment. A letter's cell
    // includes the stroke, and the cell clips the stroke ends of diagonals.
    const float HalfWeight = 0.8f;
    const float CellHeight = 6 + 2 * HalfWeight;
    const float Gap = 0.5f; // between cells, in grid units

    // In cap heights
    internal static float StrokeHalfWidth => HalfWeight / CellHeight;

    // Polylines of grid points "x y x y ...", separated by commas
    static string Glyph(char c) => c switch
    {
        'A' => "0 0 0 4 2 6 4 4 4 0, 0 2 4 2",
        'B' => "0 0 0 6 3 6 4 5 4 4 3 3 0 3, 3 3 4 2 4 1 3 0 0 0",
        'C' => "4 5 3 6 1 6 0 5 0 1 1 0 3 0 4 1",
        'D' => "0 0 0 6 2.5 6 4 4.5 4 1.5 2.5 0 0 0",
        'E' => "4 6 0 6 0 0 4 0, 0 3 3 3",
        'F' => "4 6 0 6 0 0, 0 3 3 3",
        'G' => "4 5 3 6 1 6 0 5 0 1 1 0 3 0 4 1 4 3 2 3",
        'H' => "0 0 0 6, 4 0 4 6, 0 3 4 3",
        'I' => "0 0 0 6",
        'J' => "4 6 4 1 3 0 1 0 0 1",
        'K' => "0 0 0 6, 4 6 0 2.4, 1.4 3.4 4 0",
        'L' => "0 6 0 0 4 0",
        'M' => "0 0 0 6 2 3 4 6 4 0",
        'N' => "0 0 0 6 4 0 4 6",
        'O' => "1 0 0 1 0 5 1 6 3 6 4 5 4 1 3 0 1 0",
        'P' => "0 0 0 6 3 6 4 5 4 4 3 3 0 3",
        'Q' => "1 0 0 1 0 5 1 6 3 6 4 5 4 1 3 0 1 0, 2.4 1.8 4 0",
        'R' => "0 0 0 6 3 6 4 5 4 4 3 3 0 3, 2 3 4 0",
        'S' => "4 5 3 6 1 6 0 5 0 4 1 3 3 3 4 2 4 1 3 0 1 0 0 1",
        'T' => "0 6 4 6, 2 6 2 0",
        'U' => "0 6 0 1 1 0 3 0 4 1 4 6",
        'V' => "0 6 2 0 4 6",
        'W' => "0 6 1 0 2 4 3 0 4 6",
        'X' => "0 0 4 6, 0 6 4 0",
        'Y' => "0 6 2 3 4 6, 2 3 2 0",
        'Z' => "0 6 4 6 0 0 4 0",
        '!' => "0 6 0 2.2, 0 0 0 0.01",
        _ => null
    };

    // Fills the shader arrays with the word, and returns its width in cap
    // heights. Stroke points are local to their letter, in cap heights.
    internal static float Layout(
        string word,
        Vector4[] strokes,
        Vector4[] letters,
        out int letterCount
    )
    {
        var used = 0;
        var x = 0f;
        letterCount = 0;
        foreach (var c in word)
        {
            var glyph = Glyph(c);
            if (glyph == null || letterCount == MaxLetters) continue;

            var first = used;
            var gridWidth = 0f;
            foreach (var line in glyph.Split(','))
            {
                var values = line.Split(' ', StringSplitOptions.RemoveEmptyEntries);
                for (var i = 0; i + 3 < values.Length && used < MaxStrokes; i += 2)
                {
                    var a = new Vector2(Parse(values[i]), Parse(values[i + 1]));
                    var b = new Vector2(Parse(values[i + 2]), Parse(values[i + 3]));
                    gridWidth = Mathf.Max(gridWidth, a.x, b.x);
                    a = (a + Vector2.one * HalfWeight) / CellHeight;
                    b = (b + Vector2.one * HalfWeight) / CellHeight;
                    strokes[used++] = new Vector4(a.x, a.y, b.x, b.y);
                }
            }

            var width = (gridWidth + 2 * HalfWeight) / CellHeight;
            letters[letterCount++] = new Vector4(x, width, first, used - first);
            x += width + Gap / CellHeight;
        }
        return Mathf.Max(0, x - Gap / CellHeight);
    }

    static float Parse(string value) => float.Parse(value, CultureInfo.InvariantCulture);
}

} // namespace Rvm.Demo
