import AudioToolbox

protocol SoundPlaying {
    func playPhaseEnd()
}

/// Plays a short system chime when a phase ends in the foreground.
struct SystemSoundPlayer: SoundPlaying {
    func playPhaseEnd() {
        AudioServicesPlaySystemSound(1013)
    }
}

struct MutedSoundPlayer: SoundPlaying {
    func playPhaseEnd() {}
}
