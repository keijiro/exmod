using System;
using UnityEngine;
using Object = UnityEngine.Object;

namespace Exmod {

// Plays a house beat with random extra hits, and tells the playback position.
sealed class DrumMachine
{
    // Lead time for the audio thread to get the first beat
    const double LeadIn = 0.1;

    // Public members

    public float Bpm { get; }

    // Position in quarter notes, negative until the first beat plays
    public double Position => _time / _quarter;

    public DrumMachine(GameObject output, float bpm)
    {
        Bpm = bpm;
        _quarter = 60.0 / bpm;
        _clips = DrumKit.Create(_quarter);

        AudioSettings.GetDSPBufferSize(out var size, out _);
        _bufferTime = (double)size / AudioSettings.outputSampleRate;
        for (var i = 0; i < _beats.Length; i++)
        {
            var voice = output.AddComponent<AudioSource>();
            voice.playOnAwake = false;
            _beats[i].voice = voice;
        }

        // The synthesis above takes a while, so the clock is read after it.
        _epoch = AudioSettings.dspTime + LeadIn;
        _time = -LeadIn;
    }

    // Advances the position and schedules the beats ahead of it. Returns true if the
    // current beat has an extra hit on its eighth note.
    public bool Advance(float extraHitProbability, float volume)
    {
        // At 48 kHz, a DSP clock with 1024-sample buffers ticks only 47 times a second.
        // The position moves at the display rate within the latest buffer. Staying
        // behind its end also avoids recycling a voice that is still playing.
        var end = AudioSettings.dspTime - _epoch;
        _time = Math.Clamp(_time + Time.unscaledDeltaTime, end - _bufferTime, end);
        var beat = (int)Math.Floor(Position);

        foreach (var (voice, _) in _beats) voice.volume = volume;

        // A long stall leaves beats unscheduled. They are skipped, not played late.
        if (_nextBeat <= beat)
        {
            _beats[beat % _beats.Length].hasExtraHit = false;
            _nextBeat = beat + 1;
        }

        while (_nextBeat < beat + _beats.Length)
        {
            ref var slot = ref _beats[_nextBeat % _beats.Length];
            var fill = _random.NextDouble() < extraHitProbability ? _random.Next(1, 3) : 0;
            slot.hasExtraHit = fill != 0;
            slot.voice.clip = _clips[_nextBeat % 2, fill];
            slot.voice.PlayScheduled(_epoch + _nextBeat * _quarter);
            _nextBeat++;
        }

        return beat >= 0 && _beats[beat % _beats.Length].hasExtraHit;
    }

    public void Release()
    {
        foreach (var (voice, _) in _beats)
        {
            // The voice is already gone when the scene is being torn down.
            if (voice == null) continue;
            voice.Stop();
            Object.Destroy(voice);
        }
        foreach (var clip in _clips) Object.Destroy(clip);
    }

    // Private members

    // The current beat and two future ones, because inference and shader compilation
    // can hold the main thread across a beat boundary.
    readonly (AudioSource voice, bool hasExtraHit)[] _beats = new (AudioSource, bool)[3];
    readonly System.Random _random = new();
    readonly AudioClip[,] _clips;
    readonly double _quarter;
    readonly double _bufferTime;
    readonly double _epoch;
    double _time;
    int _nextBeat;
}

} // namespace Exmod
