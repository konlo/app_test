//
//  HwatuCard.swift
//  GoStop
//
//  Created on 2026-02-08.
//

import Foundation

// MARK: - Card Month
enum Month: Int, CaseIterable, Codable {
    case january = 1, february, march, april
    case may, june, july, august
    case september, october, november, december
    
    var koreanName: String {
        switch self {
        case .january: return "송학"
        case .february: return "매조"
        case .march: return "벚꽃"
        case .april: return "흑싸리"
        case .may: return "난초"
        case .june: return "목단"
        case .july: return "홍싸리"
        case .august: return "공산"
        case .september: return "국화"
        case .october: return "단풍"
        case .november: return "오동"
        case .december: return "비"
        }
    }
    
    var englishName: String {
        switch self {
        case .january: return "Pine"
        case .february: return "Plum"
        case .march: return "Cherry"
        case .april: return "Wisteria"
        case .may: return "Iris"
        case .june: return "Peony"
        case .july: return "Bush Clover"
        case .august: return "Pampas"
        case .september: return "Chrysanthemum"
        case .october: return "Maple"
        case .november: return "Paulownia"
        case .december: return "Rain"
        }
    }
}

// MARK: - Card Type
enum CardType: String, Codable {
    case bright    // 광
    case animal    // 동물
    case ribbon    // 띠
    case junk      // 피
    
    var displayName: String {
        switch self {
        case .bright: return "Bright (광)"
        case .animal: return "Animal (동물)"
        case .ribbon: return "Ribbon (띠)"
        case .junk: return "Junk (피)"
        }
    }
}

// MARK: - Card Subtype
enum CardSubtype: String, Equatable, Codable {
    // Animal subtypes
    case godoriBird = "godoriBird"
    case godoriBirdRed = "godoriBirdRed"
    case godoriCuckoo = "godoriCuckoo"
    case butterfly = "butterfly"
    case boar = "boar"
    case goose = "goose"
    case deer = "deer"
    
    // Ribbon subtypes
    case redRibbon = "redRibbon"
    case blueRibbon = "blueRibbon"
    case greenRibbon = "greenRibbon"
    case plainRibbon = "plainRibbon"
    
    // Junk subtypes
    case doubleJunk = "doubleJunk"
    case normalJunk = "normalJunk"
    
    var isGodori: Bool {
        switch self {
        case .godoriBird, .godoriBirdRed, .godoriCuckoo:
            return true
        default:
            return false
        }
    }
}

// MARK: - Hwatu Card
struct HwatuCard: Identifiable, Equatable, Hashable, Codable {
    let id: UUID
    let month: Month
    let type: CardType
    let subtype: CardSubtype?
    let description: String
    let imageIndex: Int // 1-4, corresponds to asset name MonthX_Y
    
    init(month: Month, type: CardType, subtype: CardSubtype? = nil, description: String, imageIndex: Int) {
        self.id = UUID()
        self.month = month
        self.type = type
        self.subtype = subtype
        self.description = description
        self.imageIndex = imageIndex
    }
    
    // For display purposes
    var displayText: String {
        "\(month.englishName) - \(description)"
    }
    
    var emoji: String {
        // Simple emoji representation for MVP
        switch type {
        case .bright: return "🌟"
        case .animal: return "🦌"
        case .ribbon: return "🎀"
        case .junk: return "🍂"
        }
    }
}

struct DeckValidationReport: Codable {
    let isValid: Bool
    let totalCardCount: Int
    let monthlyCardCounts: [Int: Int]
    let monthlyUniqueImageCounts: [Int: Int]
    let errors: [String]
}

// MARK: - Card Deck Factory
class CardDeckFactory {
    static func createFullDeck() -> [HwatuCard] {
        var deck: [HwatuCard] = []
        
        // January (송학 - Pine/Crane)
        deck.append(HwatuCard(month: .january, type: .bright, description: "Bright Crane", imageIndex: 1))
        deck.append(HwatuCard(month: .january, type: .ribbon, subtype: .plainRibbon, description: "Red Poetry Ribbon", imageIndex: 2))
        deck.append(HwatuCard(month: .january, type: .junk, subtype: .normalJunk, description: "Junk", imageIndex: 3))
        deck.append(HwatuCard(month: .january, type: .junk, subtype: .normalJunk, description: "Junk", imageIndex: 4)) // Previously Animal was listed 2nd, but files might differ. Assuming standard order.
        // Correction: In standard Hwatu, Jan has Bright, Ribbon, Junk, Junk. 
        // My previous code had: Bright, Animal(Crane), Ribbon, Junk.
        // Actually Crane IS the Bright card. There is no separate animal card for Jan (except the Bright one counts as Animal in some rules? No, usually just Bright).
        // Let's stick to 1,2,3,4.
        
        // February (매조 - Plum/Bird)
        deck.append(HwatuCard(month: .february, type: .animal, subtype: .godoriBirdRed, description: "Nightingale", imageIndex: 1))
        deck.append(HwatuCard(month: .february, type: .ribbon, subtype: .redRibbon, description: "Red Ribbon", imageIndex: 2))
        deck.append(HwatuCard(month: .february, type: .junk, subtype: .normalJunk, description: "Junk 1", imageIndex: 3))
        deck.append(HwatuCard(month: .february, type: .junk, subtype: .normalJunk, description: "Junk 2", imageIndex: 4))
        
        // March (벚꽃 - Cherry)
        deck.append(HwatuCard(month: .march, type: .bright, description: "Bright Cherry", imageIndex: 1))
        deck.append(HwatuCard(month: .march, type: .ribbon, subtype: .redRibbon, description: "Red Ribbon", imageIndex: 2))
        deck.append(HwatuCard(month: .march, type: .junk, subtype: .normalJunk, description: "Junk 1", imageIndex: 3))
        deck.append(HwatuCard(month: .march, type: .junk, subtype: .normalJunk, description: "Junk 2", imageIndex: 4))
        
        // April (흑싸리 - Wisteria)
        deck.append(HwatuCard(month: .april, type: .animal, subtype: .godoriCuckoo, description: "Cuckoo", imageIndex: 1))
        deck.append(HwatuCard(month: .april, type: .ribbon, subtype: .plainRibbon, description: "Black Ribbon", imageIndex: 2))
        deck.append(HwatuCard(month: .april, type: .junk, subtype: .normalJunk, description: "Junk 1", imageIndex: 3))
        deck.append(HwatuCard(month: .april, type: .junk, subtype: .normalJunk, description: "Junk 2", imageIndex: 4))
        
        // May (난초 - Iris)
        deck.append(HwatuCard(month: .may, type: .animal, description: "Bridge", imageIndex: 1))
        deck.append(HwatuCard(month: .may, type: .ribbon, subtype: .redRibbon, description: "Red Ribbon", imageIndex: 2))
        deck.append(HwatuCard(month: .may, type: .junk, subtype: .normalJunk, description: "Junk 1", imageIndex: 3))
        deck.append(HwatuCard(month: .may, type: .junk, subtype: .normalJunk, description: "Junk 2", imageIndex: 4))
        
        // June (목단 - Peony)
        deck.append(HwatuCard(month: .june, type: .animal, subtype: .butterfly, description: "Butterfly", imageIndex: 1))
        deck.append(HwatuCard(month: .june, type: .ribbon, subtype: .blueRibbon, description: "Blue Ribbon", imageIndex: 2))
        deck.append(HwatuCard(month: .june, type: .junk, subtype: .normalJunk, description: "Junk 1", imageIndex: 3))
        deck.append(HwatuCard(month: .june, type: .junk, subtype: .normalJunk, description: "Junk 2", imageIndex: 4))
        
        // July (홍싸리 - Bush Clover)
        deck.append(HwatuCard(month: .july, type: .animal, subtype: .boar, description: "Boar", imageIndex: 1))
        deck.append(HwatuCard(month: .july, type: .ribbon, subtype: .plainRibbon, description: "Red Ribbon", imageIndex: 2))
        deck.append(HwatuCard(month: .july, type: .junk, subtype: .normalJunk, description: "Junk 1", imageIndex: 3))
        deck.append(HwatuCard(month: .july, type: .junk, subtype: .normalJunk, description: "Junk 2", imageIndex: 4))
        
        // August (공산 - Pampas)
        deck.append(HwatuCard(month: .august, type: .bright, description: "Bright Moon", imageIndex: 1))
        deck.append(HwatuCard(month: .august, type: .animal, subtype: .goose, description: "Geese", imageIndex: 2))
        deck.append(HwatuCard(month: .august, type: .junk, subtype: .normalJunk, description: "Junk 1", imageIndex: 3))
        deck.append(HwatuCard(month: .august, type: .junk, subtype: .normalJunk, description: "Junk 2", imageIndex: 4))
        
        // September (국화 - Chrysanthemum)
        deck.append(HwatuCard(month: .september, type: .animal, description: "Cup", imageIndex: 1)) // Double junk/Animal? Cup is 10 points.
        deck.append(HwatuCard(month: .september, type: .ribbon, subtype: .blueRibbon, description: "Blue Ribbon", imageIndex: 2))
        deck.append(HwatuCard(month: .september, type: .junk, subtype: .normalJunk, description: "Junk 1", imageIndex: 3))
        deck.append(HwatuCard(month: .september, type: .junk, subtype: .normalJunk, description: "Junk 2", imageIndex: 4))
        
        // October (단풍 - Maple)
        deck.append(HwatuCard(month: .october, type: .animal, subtype: .deer, description: "Deer", imageIndex: 1))
        deck.append(HwatuCard(month: .october, type: .ribbon, subtype: .blueRibbon, description: "Blue Ribbon", imageIndex: 2))
        deck.append(HwatuCard(month: .october, type: .junk, subtype: .normalJunk, description: "Junk 1", imageIndex: 3))
        deck.append(HwatuCard(month: .october, type: .junk, subtype: .normalJunk, description: "Junk 2", imageIndex: 4))
        
        // November (오동 - Paulownia)
        deck.append(HwatuCard(month: .november, type: .bright, description: "Bright Phoenix", imageIndex: 1))
        deck.append(HwatuCard(month: .november, type: .junk, subtype: .doubleJunk, description: "Double Junk", imageIndex: 2)) // Colored junk often
        deck.append(HwatuCard(month: .november, type: .junk, subtype: .normalJunk, description: "Junk 1", imageIndex: 3))
        deck.append(HwatuCard(month: .november, type: .junk, subtype: .normalJunk, description: "Junk 2", imageIndex: 4))
        
        // December (비 - Rain)
        deck.append(HwatuCard(month: .december, type: .bright, description: "Rain Bright", imageIndex: 1))
        deck.append(HwatuCard(month: .december, type: .animal, description: "Phoenix", imageIndex: 2)) // Bird on willow
        deck.append(HwatuCard(month: .december, type: .ribbon, subtype: .plainRibbon, description: "Red Ribbon", imageIndex: 3))
        deck.append(HwatuCard(month: .december, type: .junk, subtype: .doubleJunk, description: "Lightning Double", imageIndex: 4))
        
        return deck
    }
    
    static func validateFullDeckDefinition() -> DeckValidationReport {
        validateDeck(createFullDeck())
    }
    
    static func validateDeck(_ deck: [HwatuCard]) -> DeckValidationReport {
        var errors: [String] = []
        var monthCounts: [Int: Int] = [:]
        var monthImageSets: [Int: Set<Int>] = [:]
        var monthImagePairs = Set<String>()
        
        for card in deck {
            let month = card.month.rawValue
            monthCounts[month, default: 0] += 1
            monthImageSets[month, default: []].insert(card.imageIndex)
            
            if !(1...4).contains(card.imageIndex) {
                errors.append("Month \(month) has invalid imageIndex \(card.imageIndex).")
            }
            
            let pairKey = "\(month)-\(card.imageIndex)"
            if monthImagePairs.contains(pairKey) {
                errors.append("Duplicate art slot detected for month \(month), imageIndex \(card.imageIndex).")
            } else {
                monthImagePairs.insert(pairKey)
            }
        }
        
        if deck.count != 48 {
            errors.append("Deck must contain exactly 48 cards, found \(deck.count).")
        }
        
        let expectedImageIndexes: Set<Int> = [1, 2, 3, 4]
        for month in Month.allCases {
            let monthValue = month.rawValue
            let monthCount = monthCounts[monthValue, default: 0]
            if monthCount != 4 {
                errors.append("Month \(monthValue) must contain 4 cards, found \(monthCount).")
            }
            
            let imageSet = monthImageSets[monthValue] ?? []
            if imageSet.count != 4 {
                errors.append("Month \(monthValue) must have 4 distinct images, found \(imageSet.count).")
            }
            if imageSet != expectedImageIndexes {
                errors.append("Month \(monthValue) image indexes must be [1,2,3,4], found \(Array(imageSet).sorted()).")
            }
        }
        
        var monthlyUniqueImageCounts: [Int: Int] = [:]
        for month in Month.allCases {
            let monthValue = month.rawValue
            monthlyUniqueImageCounts[monthValue] = monthImageSets[monthValue]?.count ?? 0
            monthCounts[monthValue] = monthCounts[monthValue, default: 0]
        }
        
        return DeckValidationReport(
            isValid: errors.isEmpty,
            totalCardCount: deck.count,
            monthlyCardCounts: monthCounts,
            monthlyUniqueImageCounts: monthlyUniqueImageCounts,
            errors: errors
        )
    }
}
