//
//  Player.swift
//  GoStop
//
//  Created on 2026-02-08.
//

import Foundation

struct Player: Identifiable, Codable {
    let id: UUID
    let name: String
    let isAI: Bool
    
    var handCards: [HwatuCard]
    var capturedCards: CapturedCards
    var score: Int
    var goCount: Int
    var lastGoScore: Int // Score when last Go was declared
    var hasShake: Bool
    var scoreBreakdown: [String] = [] // Added for tooltip
    
    init(name: String, isAI: Bool) {
        self.id = UUID()
        self.name = name
        self.isAI = isAI
        self.handCards = []
        self.capturedCards = CapturedCards()
        self.score = 0
        self.goCount = 0
        self.lastGoScore = 0
        self.hasShake = false
    }
    
    mutating func addToHand(_ card: HwatuCard) {
        handCards.append(card)
    }
    
    mutating func removeFromHand(_ card: HwatuCard) {
        if let index = handCards.firstIndex(of: card) {
            handCards.remove(at: index)
        }
    }
    
    mutating func capture(_ card: HwatuCard) {
        switch card.type {
        case .bright:
            capturedCards.brights.append(card)
        case .animal:
            capturedCards.animals.append(card)
        case .ribbon:
            capturedCards.ribbons.append(card)
        case .junk:
            capturedCards.junks.append(card)
        }
    }
    
    mutating func captureMultiple(_ cards: [HwatuCard]) {
        for card in cards {
            capture(card)
        }
    }
    
    mutating func popJunk(count: Int) -> [HwatuCard] {
        capturedCards.popJunk(count: count)
    }
    
    var allCapturedCards: [HwatuCard] {
        capturedCards.allCards
    }
}

struct CapturedCards: Codable {
    var brights: [HwatuCard] = []
    var animals: [HwatuCard] = []
    var ribbons: [HwatuCard] = []
    var junks: [HwatuCard] = []
    
    var brightCount: Int { brights.count }
    var animalCount: Int { animals.count }
    var ribbonCount: Int { ribbons.count }
    
    var junkCount: Int {
        junks.reduce(0) { total, card in
            total + (card.subtype == .doubleJunk ? 2 : 1)
        }
    }
    
    var totalCards: Int {
        brights.count + animals.count + ribbons.count + junks.count
    }
    
    var allCards: [HwatuCard] {
        brights + animals + ribbons + junks
    }
    
    // Special sets
    var hasGodori: Bool {
        let godoriCards = animals.filter { card in
            card.subtype?.isGodori == true
        }
        return godoriCards.count == 3
    }
    
    var hasRedRibbonSet: Bool {
        let redRibbons = ribbons.filter { $0.subtype == .redRibbon }
        return redRibbons.count == 3
    }
    
    var hasBlueRibbonSet: Bool {
        let blueRibbons = ribbons.filter { $0.subtype == .blueRibbon }
        return blueRibbons.count == 3
    }
    
    var hasGreenRibbonSet: Bool {
        let greenRibbons = ribbons.filter { $0.subtype == .greenRibbon }
        return greenRibbons.count == 3
    }
    mutating func popJunk(count: Int) -> [HwatuCard] {
        // Prioritize removing Single Junk (value 1) over Double Junk (value 2)
        // Sort: Single Junks at start, Double Junks at end
        junks.sort { card1, card2 in
             let v1 = card1.subtype == .doubleJunk ? 2 : 1
             let v2 = card2.subtype == .doubleJunk ? 2 : 1
             return v1 < v2
        }
        
        var removed: [HwatuCard] = []
        for _ in 0..<count {
            if !junks.isEmpty {
                 removed.append(junks.removeFirst())
            }
        }
        return removed
    }
}
