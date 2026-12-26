using System;
using Random = UnityEngine.Random;

namespace Rvm.Demo {

// The tempo clock of the effects. A shot starts on every quarter note and, at
// random, also on the eighth note after it.
[Serializable]
public sealed class BeatSequencer
{
    [field:UnityEngine.SerializeField, UnityEngine.Range(60, 200)]
    public float Tempo { get; set; } = 120;

    [field:UnityEngine.SerializeField, UnityEngine.Range(0, 1)]
    public float OffbeatChance { get; set; } = 0.35f;

    double _origin;
    long _eighth = -1;
    bool _offbeat;

    // Places beat zero at the given time. The first call starts a shot even if it
    // comes so late that it falls on an off-beat.
    internal void Restart(double time) =>
        (_origin, _eighth, _offbeat) = (time, -1, true);

    // Reports a shot starting since the previous call, with its start time and
    // the time until the next one. The off-beat is decided on the beat before it,
    // so that each shot knows how long it has to settle. Music sync would replace
    // the time passed here with the playback position.
    internal bool TryAdvance(double time, out double start, out double duration)
    {
        var eighthLength = 30.0 / Tempo;
        var eighth = (long)Math.Floor((time - _origin) / eighthLength);
        (start, duration) = (_origin + eighth * eighthLength, eighthLength);
        if (eighth == _eighth) return false;
        _eighth = eighth;

        if (eighth % 2 != 0) return _offbeat;

        _offbeat = Random.value < OffbeatChance;
        if (!_offbeat) duration *= 2;
        return true;
    }
}

} // namespace Rvm.Demo
