using System;
using UnityEngine;

namespace Exmod {

[CreateAssetMenu(menuName = "Exmod/Palette Set")]
public sealed class PaletteSet : ScriptableObject
{
    // Three key colors that every effect is painted with
    [Serializable]
    public struct Palette
    {
        public string Name;
        [ColorUsage(false)] public Color Color1;
        [ColorUsage(false)] public Color Color2;
        [ColorUsage(false)] public Color Color3;

        public Palette(string name, uint color1, uint color2, uint color3)
        {
            Name = name;
            Color1 = FromHex(color1);
            Color2 = FromHex(color2);
            Color3 = FromHex(color3);
        }

        static Color FromHex(uint hex) =>
            new Color32((byte)(hex >> 16), (byte)(hex >> 8), (byte)hex, 255);
    }

    // Defaults for a new asset. Palettes.asset holds its own copy, which is what the
    // scene uses.
    [field:SerializeField]
    public Palette[] Palettes { get; private set; } =
    {
        new("Primary", 0xff2a1f, 0x1238ff, 0xffd800),
        new("Process", 0x00aeff, 0xff0a78, 0xfff000),
        new("Arcade", 0xff2e63, 0x08d9d6, 0x2b1670),
        new("Riso", 0x0a3cff, 0xff5fa2, 0xffe23d),
        new("Citrus", 0xff6a00, 0xc8ff00, 0x5a00c8),
        new("Signal", 0xe4002b, 0x101c8c, 0xffc400),
        new("Mint", 0x00f0b5, 0xff4b1f, 0x3a0ca3),
        new("Acid", 0xb6ff00, 0xff00a8, 0x0a1fb4),
        new("Tropic", 0xff8a00, 0x00c2b2, 0xd6004f),
        new("Laser", 0x39ff5a, 0x7b1fff, 0xff5bd0),
        new("Sunset", 0xff3d00, 0xffb000, 0x7a00a8),
        new("Lagoon", 0x00d5ff, 0x0b2fd0, 0xff5470),
        new("Candy", 0xff3fa4, 0xffe600, 0x00b3e6),
        new("Jungle", 0x00a651, 0xff2d55, 0xffe94a)
    };
}

} // namespace Exmod
