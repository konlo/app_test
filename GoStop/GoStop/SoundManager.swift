//
//  SoundManager.swift
//  GoStop
//
//  Created on 2026-02-08.
//

import Foundation
import AVFoundation
import AudioToolbox

class SoundManager {
    static let shared = SoundManager()
    
    private var players: [SoundType: AVAudioPlayer] = [:]
    
    enum SoundType: String, CaseIterable {
        case flip = "sfx_flip"       // Card flip/draw
        case stick = "sfx_stick"     // Card touching table (sticking)
        case match = "sfx_match"     // Successful match
        case boom = "sfx_boom"       // Bomb/Jjok event
        case dadak = "sfx_dadak"     // Dadak event
        case go = "sfx_go"           // Go declaration
        case stop = "sfx_stop"       // Stop declaration
        case win = "sfx_win"         // Game Win
        case lose = "sfx_lose"       // Game Lose
        case shuck = "sfx_shuck"     // Shaking sound
        case puk = "sfx_puk"         // Puk (Poop) sound
        case start = "sfx_start"     // Game Startsh
    }
    
    private init() {
        // Preload sounds if possible
        preloadSounds()
    }
    
    private func preloadSounds() {
        for type in SoundType.allCases {
            if let url = Bundle.main.url(forResource: type.rawValue, withExtension: "mp3") ??
                         Bundle.main.url(forResource: type.rawValue, withExtension: "wav") {
                do {
                    let player = try AVAudioPlayer(contentsOf: url)
                    player.prepareToPlay()
                    players[type] = player
                } catch {
                    print("Could not load sound: \(type.rawValue)")
                }
            }
        }
    }
    
    func play(_ type: SoundType) {
        // 1. Try playing custom sound file
        if let player = players[type] {
            if player.isPlaying {
                player.stop()
                player.currentTime = 0
            }
            player.play()
        } else {
            // 2. Fallback to System Sounds if file missing
            playFallbackSystemSound(for: type)
        }
    }
    
    private let synthesizer = AVSpeechSynthesizer()
    
    // Configurable voice settings
    private func speak(_ text: String) {
        // Stop previous speech if any (to make it snappy)
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        
        let utterance = AVSpeechUtterance(string: text)
        // Prefer Korean voice
        utterance.voice = AVSpeechSynthesisVoice(language: "ko-KR")
        utterance.rate = 0.55 // Slightly faster than default
        utterance.pitchMultiplier = 1.1 // Slightly higher pitch for excitement
        
        synthesizer.speak(utterance)
    }
    
    private func playFallbackSystemSound(for type: SoundType) {
        // Use Speech Synthesis for "Vocal" sounds
        switch type {
        case .go:
            speak("고!")
            return
        case .stop:
            speak("스톱!")
            return
        case .boom:
            speak("쪽!")
            return
        case .dadak:
            speak("따닥!")
            return
        case .puk:
            speak("뻑!")
            return
        case .win:
            speak("승리!")
            return
        case .lose:
            speak("패배...")
            return
        case .start:
            speak("자, 시작합니다!")
            return
        default:
            break
        }
        
        // Use System Sounds for Mechanical sounds (Flip, Stick, Match)
        // Note: 1104 is "Tock" (Keyboard click), close to card snap.
        // 1105 is similar.
        let soundID: SystemSoundID
        
        switch type {
        case .flip:
            soundID = 1104 // Tock
        case .stick:
            soundID = 1103 // Tink
        case .match:
            soundID = 1104 // Snap!
        default:
            soundID = 1104
        }
        
        AudioServicesPlaySystemSound(soundID)
    }
}
