using UnityEngine;
using static System.Math;

namespace Rvm.Demo {

sealed class DrumKit
{
    const int Rate = 48000;
    const int Length = Rate * 60 / OutputDisplay.MinBpm;

    readonly float[] _kick = new float[Length];
    readonly float[] _snare = new float[Length];
    readonly float[] _open = new float[Length / 4];
    readonly float[] _closed = new float[Length / 4];
    float[] _samples;

    // Keep the pitch and envelopes in seconds. Tempo changes only move
    // the attacks within the beat.
    public DrumKit()
    {
        var random = new System.Random(123);
        double previous = 0;

        for (var i = 0; i < Length; i++)
        {
            var t = (double)i / Rate;
            var noise = random.NextDouble() * 2 - 1;

            // Integrate two exponential pitch drops for the initial click
            // and the slower bend down to the 51 Hz fundamental.
            var phase = 51 * t + 2.4 * (1 - Exp(-36 * t)) + 0.6 * (1 - Exp(-400 * t));
            _kick[i] = (float)(Tanh(1.8 * Sin(2 * PI * phase)) * Exp(-8 * t));

            var body = Sin(2 * PI * 185 * t) + 0.5 * Sin(2 * PI * 332 * t);
            _snare[i] = (float)(0.5 * body * Exp(-30 * t) + noise * Exp(-17 * t));

            if (i >= _open.Length) continue;
            var high = noise - previous;
            previous = noise;
            _open[i] = (float)(high * 0.13 * Exp(-23 * t));
            _closed[i] = (float)(high * 0.075 * Exp(-100 * t));
        }
    }

    public void Render(AudioSource voice, double quarter, int backbeat, int fill)
    {
        var length = (int)Round(Rate * quarter);
        if (_samples?.Length != length) _samples = new float[length];
        if (voice.clip == null || voice.clip.samples != length)
        {
            Object.Destroy(voice.clip);
            voice.clip = AudioClip.Create("Drums", length, 1, Rate, false);
        }

        for (var i = 0; i < length; i++)
        {
            var mix = _kick[i] + backbeat * 0.65f * _snare[i];
            var j = i - length / 2;
            if (j >= 0 && fill == 1) mix += 0.8f * _kick[j];
            if (j >= 0 && fill == 2) mix += 0.5f * _snare[j];

            // Leave space for the open hat on the "and". Push the quiet
            // sixteenths slightly late without shifting the cuts.
            var step = i * 4 / length;
            var age = i - (step * length + 3) / 4 - (step % 2 == 1 ? (int)(Rate * 0.012) : 0);
            if (age >= 0) mix += step == 2 ? _open[age] : _closed[age];

            // Fade any remaining bass tail before the next attack.
            var fade = Min(1.0, (length - 1 - i) / (Rate * 0.008));
            _samples[i] = (float)(0.9 * Tanh(mix) * fade);
        }
        voice.clip.SetData(_samples, 0);
    }
}

} // namespace Rvm.Demo
