using System;
using UnityEngine;
using Object = UnityEngine.Object;

namespace Rvm.Demo {

sealed class DrumMachine
{
    public const double Quarter = 60.0 / 120;

    // Keep the playing beat and two future beats. Inference and shader
    // warmup can hold the main thread across a beat boundary.
    readonly (AudioSource voice, bool offbeat)[] _beats = new (AudioSource, bool)[3];
    readonly System.Random _random = new();
    readonly AudioClip[,] _clips = DrumKit.Create(Quarter);
    readonly double _bufferTime;
    double _epoch = double.NaN;
    double _time;
    int _nextBeat;

    public DrumMachine(GameObject output)
    {
        AudioSettings.GetDSPBufferSize(out var size, out _);
        _bufferTime = (double)size / AudioSettings.outputSampleRate;
        for (var i = 0; i < _beats.Length; i++)
        {
            var voice = output.AddComponent<AudioSource>();
            voice.playOnAwake = false;
            _beats[i].voice = voice;
        }
    }

    public (double time, bool offbeat) Advance(float chance, float volume)
    {
        var now = AudioSettings.dspTime;
        if (double.IsNaN(_epoch))
        {
            _epoch = now + 0.1;
            _time = now - _epoch;
        }
        else
        {
            // At 48 kHz a 1024-sample DSP clock ticks only 47 times a second.
            // Animate at display rate within the latest buffer. Staying behind
            // its end also keeps us from recycling a voice that's still playing.
            var end = now - _epoch;
            _time = Math.Clamp(_time + Time.unscaledDeltaTime, end - _bufferTime, end);
        }
        var beat = (int)Math.Floor(_time / Quarter);

        foreach (var (voice, _) in _beats) voice.volume = volume;

        // Skip expired slots after a long stall. Never replay missed kicks.
        if (_nextBeat <= beat)
        {
            _beats[beat % _beats.Length].offbeat = false;
            _nextBeat = beat + 1;
        }
        while (_nextBeat < beat + _beats.Length)
        {
            ref var slot = ref _beats[_nextBeat % _beats.Length];
            var fill = _random.NextDouble() < chance ? _random.Next(1, 3) : 0;
            slot.offbeat = fill != 0;
            slot.voice.clip = _clips[_nextBeat % 2, fill];
            slot.voice.PlayScheduled(_epoch + _nextBeat * Quarter);
            _nextBeat++;
        }

        return (_time, beat >= 0 && _beats[beat % _beats.Length].offbeat);
    }

    public void Release()
    {
        foreach (var (voice, _) in _beats)
        {
            voice.Stop();
            Object.Destroy(voice);
        }
        foreach (var clip in _clips) Object.Destroy(clip);
    }
}

} // namespace Rvm.Demo
