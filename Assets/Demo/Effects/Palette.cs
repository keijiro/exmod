using System;
using UnityEngine;

namespace Rvm.Demo {

// Three saturated key colors. Effects combine them with the neutral black and
// white that all palettes share.
[Serializable]
public struct Palette
{
    [field:SerializeField] public string Name { get; set; }
    [field:SerializeField] public Color First { get; set; }
    [field:SerializeField] public Color Second { get; set; }
    [field:SerializeField] public Color Third { get; set; }

    public Palette(string name, uint first, uint second, uint third)
    {
        Name = name;
        First = FromHex(first);
        Second = FromHex(second);
        Third = FromHex(third);
    }

    // Each default has a dark, a middle and a light color, which tonal effects
    // map to shadows, midtones and highlights.
    internal static Palette[] CreateDefaults() => new[]
    {
        new Palette("Neon", 0x2A0A6B, 0xFF2E88, 0x2BE8FF),
        new Palette("Citrus", 0x17176E, 0xFF5A14, 0xFFD60A),
        new Palette("Poster", 0xB8002E, 0xFF9A1F, 0xFFF1CF),
        new Palette("Marine", 0x0036A8, 0x00C2A0, 0xF2FF4F),
        new Palette("Acid", 0x5A0FD6, 0xFF4A12, 0xC8FF1E),
        new Palette("Night", 0x14063A, 0xF5146E, 0x45FFD2),
        new Palette("Candy", 0x3B12A6, 0xF72585, 0xFFE59E),
        new Palette("Garden", 0x00473A, 0xFF5C8D, 0xFFE24A)
    };

    static Color FromHex(uint rgb) =>
        new Color32((byte)(rgb >> 16), (byte)(rgb >> 8), (byte)rgb, 255);
}

} // namespace Rvm.Demo
