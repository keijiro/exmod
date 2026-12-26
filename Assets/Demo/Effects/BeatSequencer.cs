using System;
using UnityEngine;

namespace Rvm.Demo {

// The tempo clock of the effects, which follows the drums. A shot starts on
// every quarter note and also on the eighth note after it when the drums have an
// extra hit there.
[Serializable]
public sealed class BeatSequencer
{
    [field:SerializeField, Range(60, 200)]
    public float Tempo { get; set; } = 120;

    [field:SerializeField, Range(0, 1)]
    public float OffbeatChance { get; set; } = 0.35f;

    [field:SerializeField, Range(0, 1)]
    public float DrumVolume { get; set; } = 0.6f;

    GameObject _output;
    DrumMachine _drums;
    double _start;

    // Starts the drums, which play through the given object.
    internal void Start(GameObject output)
    {
        _output = output;
        _drums = new DrumMachine(output, Tempo);
        _start = double.NaN;
    }

    internal void Stop()
    {
        _drums?.Release();
        _drums = null;
    }

    // Gives the playback position, and reports a shot starting since the previous
    // call, with its start time and the time until the next one. The drums decide
    // the off-beat hits ahead, so that each shot knows how long it has to settle.
    internal bool TryAdvance(out double time, out double start, out double duration)
    {
        // The clips are synthesized to the length of a beat, so a new tempo needs
        // a new set. The current shot stays until the restarted drums come in.
        if (_drums.Tempo != Tempo)
        {
            _drums.Release();
            _drums = new DrumMachine(_output, Tempo);
        }

        int beat;
        bool offbeat;
        (time, beat, start, offbeat) = _drums.Advance(OffbeatChance, DrumVolume);

        duration = _drums.Quarter;
        if (offbeat)
        {
            duration /= 2;
            if (time >= start + duration) start += duration;
        }

        if (beat < 0 || start == _start) return false;
        _start = start;
        return true;
    }
}

} // namespace Rvm.Demo
