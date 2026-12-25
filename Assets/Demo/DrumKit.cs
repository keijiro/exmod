using UnityEngine;
using static System.Math;

namespace Rvm.Demo {

static class DrumKit
{
    const int Rate = 48000;

    // Six one-beat clips cover the backbeat and all three offbeat choices.
    // Synthesize once so the audio thread only has to play sample data.
    public static AudioClip[,] Create(double quarter)
    {
        var length = (int)(Rate * quarter);
        var samples = new float[length];
        var kick = new float[length];
        var snare = new float[length];
        var hats = new float[length];
        var random = new System.Random(123);
        double previous = 0;

        for (var i = 0; i < length; i++)
        {
            var t = (double)i / Rate;
            var noise = random.NextDouble() * 2 - 1;
            var high = noise - previous;
            previous = noise;

            // Integrate two exponential pitch drops for the initial click
            // and the slower bend down to the 51 Hz fundamental.
            var phase = 51 * t + 2.4 * (1 - Exp(-36 * t)) + 0.6 * (1 - Exp(-400 * t));
            kick[i] = (float)(Tanh(1.8 * Sin(2 * PI * phase)) * Exp(-8 * t));

            var body = Sin(2 * PI * 185 * t) + 0.5 * Sin(2 * PI * 332 * t);
            snare[i] = (float)(0.5 * body * Exp(-30 * t) + noise * Exp(-17 * t));

            // Leave space for the open hat on the "and". Push the quiet
            // sixteenths slightly late without shifting the cuts.
            var step = i * 4 / length;
            var age = t - step * quarter / 4 - (step % 2 == 1 ? 0.012 : 0);
            if (age >= 0)
                hats[i] = (float)(high * (step == 2 ? 0.13 * Exp(-23 * age) :
                                                      0.075 * Exp(-100 * age)));
        }

        var clips = new AudioClip[2, 3];
        for (var backbeat = 0; backbeat < 2; backbeat++)
        for (var fill = 0; fill < 3; fill++)
        {
            for (var i = 0; i < length; i++)
            {
                var mix = kick[i] + hats[i] + backbeat * 0.65f * snare[i];
                var j = i - length / 2;
                if (j >= 0 && fill == 1) mix += 0.8f * kick[j];
                if (j >= 0 && fill == 2) mix += 0.5f * snare[j];

                // Fade any remaining bass tail before the next attack.
                var fade = Min(1.0, (length - 1 - i) / (Rate * 0.008));
                samples[i] = (float)(0.9 * Tanh(mix) * fade);
            }

            var clip = AudioClip.Create($"Drums {backbeat}/{fill}", length, 1, Rate, false);
            clip.SetData(samples, 0);
            clips[backbeat, fill] = clip;
        }
        return clips;
    }
}

} // namespace Rvm.Demo
