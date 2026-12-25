using System;
using UnityEngine;

namespace Rvm.Demo {

// All times are relative to the first picture. A video loop is a new inference
// stream but shouldn't restart the music or draw a new deck.
sealed class BeatSequence
{
    const double Eighth = 60.0 / 120 / 2;
    readonly System.Random _random = new();
    readonly int[] _deck;
    int _remaining;
    double _next;
    double _start;
    int _palette = -1;

    public int Pass { get; private set; } = -1;
    public Vector4 Variation { get; private set; }
    public Vector2 Offset { get; private set; }
    public float Scale { get; private set; }
    public float Decay { get; private set; }
    public (Color ink, Color accent, Color paper) Colors => Palettes[_palette];

    public BeatSequence(int passCount)
    {
        _deck = new int[passCount];
        for (var i = 0; i < passCount; i++) _deck[i] = i;
    }

    public void Advance(double time, float offbeatChance, float paletteChance)
    {
        if (time >= _next)
        {
            // Decide the upbeat in advance so even the shortest hit has time
            // to settle. Skip missed bars after a stall without drifting.
            var downbeat = Math.Floor(time / (2 * Eighth)) * (2 * Eighth);
            if (_next <= downbeat)
            {
                _start = downbeat;
                _next = downbeat + (_random.NextDouble() < offbeatChance ? 1 : 2) * Eighth;
            }
            if (time >= _next)
            {
                _start = _next;
                _next += Eighth;
            }

            Pass = Draw();
            if (_palette < 0) _palette = _random.Next(Palettes.Length);
            else if (_random.NextDouble() < paletteChance)
                _palette = (_palette + _random.Next(1, Palettes.Length)) % Palettes.Length;

            var angle = Range(0, 2 * Mathf.PI);
            Variation = new Vector4(Mathf.Cos(angle), Mathf.Sin(angle), Range(0, 1), Range(0, 1));
            Offset = new Vector2(Range(-0.22f, 0.22f), Range(-0.12f, 0.12f));
            Scale = Range(0, 1);
        }

        var phase = (float)((time - _start) / (_next - _start));
        var tail = Mathf.Exp(-6);
        Decay = (Mathf.Exp(-6 * phase) - tail) / (1 - tail);
    }

    int Draw()
    {
        // Draw without replacement, including across the shuffle boundary.
        if (_remaining == 0) _remaining = _deck.Length;
        var index = _random.Next(_remaining);
        if (_deck[index] == Pass && _remaining > 1)
            index = (index + 1) % _remaining;
        var pass = _deck[index];
        _deck[index] = _deck[--_remaining];
        _deck[_remaining] = pass;
        return pass;
    }

    float Range(float min, float max) => Mathf.Lerp(min, max, (float)_random.NextDouble());

    // Each screen print has a dark ink, a saturated middle tone and a bright
    // stock. Keep their value order even when the hue order reverses.
    static readonly (Color, Color, Color)[] Palettes =
    {
        (RGB(0x20105F), RGB(0xFF274D), RGB(0xFFE536)),
        (RGB(0x001953), RGB(0x1960FF), RGB(0xBBFF00)),
        (RGB(0x42004B), RGB(0xFF2A9F), RGB(0x29FFE0)),
        (RGB(0x071E28), RGB(0x00C59A), RGB(0xF7FB68)),
        (RGB(0x400516), RGB(0xFF481A), RGB(0xFFA5E6)),
        (RGB(0x161236), RGB(0x8A3CFF), RGB(0x58F8FF)),
        (RGB(0x002C38), RGB(0xFF4141), RGB(0xB9FFE2)),
        (RGB(0x3B003C), RGB(0xA937FF), RGB(0xFFDF49)),
        (RGB(0x171242), RGB(0x007AFF), RGB(0xFFBD9E)),
        (RGB(0x220055), RGB(0xFF0066), RGB(0xC4FF42)),
        (RGB(0x092055), RGB(0xFF6700), RGB(0x67F7FF)),
        (RGB(0x062F21), RGB(0x00B754), RGB(0xFFD4FD))
    };

    static Color RGB(int hex) =>
        new Color32((byte)(hex >> 16), (byte)(hex >> 8), (byte)hex, 255);
}

} // namespace Rvm.Demo
