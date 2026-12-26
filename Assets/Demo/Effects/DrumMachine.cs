using System;
using UnityEngine;
using Object = UnityEngine.Object;

namespace Rvm.Demo {

// Schedules the drum clips ahead of the audio clock and reports the playback
// position. All times are on the AudioSettings.dspTime clock, so they stay
// continuous when the machine is replaced to change the tempo.
sealed class DrumMachine
{
    // Keep the playing beat and two future beats. Inference and shader
    // warmup can hold the main thread across a beat boundary.
    readonly (AudioSource voice, bool offbeat)[] _beats = new (AudioSource, bool)[3];
    readonly System.Random _random = new();
    readonly AudioClip[,] _clips;
    readonly double _bufferTime;
    readonly double _epoch;
    double _time;
    int _nextBeat;

    public float Tempo { get; }
    public double Quarter { get; }

    public DrumMachine(GameObject output, float tempo)
    {
        (Tempo, Quarter) = (tempo, 60.0 / tempo);
        _clips = DrumKit.Create(Quarter);

        AudioSettings.GetDSPBufferSize(out var size, out _);
        _bufferTime = (double)size / AudioSettings.outputSampleRate;
        for (var i = 0; i < _beats.Length; i++)
        {
            var voice = output.AddComponent<AudioSource>();
            voice.playOnAwake = false;
            _beats[i].voice = voice;
        }

        // Read the clock after the synthesis, which takes a while.
        _time = AudioSettings.dspTime;
        _epoch = _time + 0.1;
    }

    // Returns the playback position, the start of the beat playing there, and
    // whether that beat has an extra hit on its off-beat. The index of the beat is
    // negative until the first one plays.
    public (double time, int beat, double start, bool offbeat)
      Advance(float chance, float volume)
    {
        // At 48 kHz a 1024-sample DSP clock ticks only 47 times a second.
        // Animate at display rate within the latest buffer. Staying behind
        // its end also keeps us from recycling a voice that's still playing.
        var end = AudioSettings.dspTime;
        _time = Math.Clamp(_time + Time.unscaledDeltaTime, end - _bufferTime, end);
        var beat = (int)Math.Floor((_time - _epoch) / Quarter);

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

        var offbeat = beat >= 0 && _beats[beat % _beats.Length].offbeat;
        return (_time, beat, _epoch + beat * Quarter, offbeat);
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
