//
//  GameState.swift
//  GoStop
//
//  Created on 2026-02-08.
//

import Foundation

enum GamePhase: String, Codable {
    case setup
    case dealing
    case playing
    case scoring
    case gameOver
}

enum TurnStep: String, Codable {
    case selectHandCard
    case matchHandCard
    case drawCard
    case matchDrawnCard
    case turnComplete
    case decision // Go or Stop decision
}

// MARK: - Animation Types
struct FlyingCard: Identifiable, Equatable, Codable {
    var id = UUID()
    let card: HwatuCard
    let startPosition: CGPoint
    let endPosition: CGPoint
}

struct MatchEffect: Identifiable, Equatable, Codable {
    var id: UUID = UUID()
    let card: HwatuCard // The table card being matched
    let type: MatchType
    
    enum MatchType: String, Codable {
        case match
        case boom // 쪽
        case dadak // 따닥
    }
}

class GameState: ObservableObject, Codable {
    enum CodingKeys: String, CodingKey {
        case players, tableCards, drawPile, currentPlayerIndex, gamePhase, turnStep
        case goDeclarerIndex, gameResult, message
        case isReplayMode, currentReplayIndex, isPaused
        case pendingMatchCard // Expose pending match context to API clients
    }
    
    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.players = try container.decode([Player].self, forKey: .players)
        self.tableCards = try container.decode([HwatuCard].self, forKey: .tableCards)
        self.drawPile = try container.decode([HwatuCard].self, forKey: .drawPile)
        self.currentPlayerIndex = try container.decode(Int.self, forKey: .currentPlayerIndex)
        self.gamePhase = try container.decode(GamePhase.self, forKey: .gamePhase)
        self.turnStep = try container.decode(TurnStep.self, forKey: .turnStep)
        self.goDeclarerIndex = try container.decodeIfPresent(Int.self, forKey: .goDeclarerIndex)
        self.gameResult = try container.decodeIfPresent(GameResult.self, forKey: .gameResult)
        self.message = try container.decode(String.self, forKey: .message)
        self.isReplayMode = try container.decodeIfPresent(Bool.self, forKey: .isReplayMode) ?? false
        self.currentReplayIndex = try container.decodeIfPresent(Int.self, forKey: .currentReplayIndex) ?? 0
        self.isPaused = try container.decodeIfPresent(Bool.self, forKey: .isPaused) ?? false
        self.pendingMatchCard = try container.decodeIfPresent(HwatuCard.self, forKey: .pendingMatchCard)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(players, forKey: .players)
        try container.encode(tableCards, forKey: .tableCards)
        try container.encode(drawPile, forKey: .drawPile)
        try container.encode(currentPlayerIndex, forKey: .currentPlayerIndex)
        try container.encode(gamePhase, forKey: .gamePhase)
        try container.encode(turnStep, forKey: .turnStep)
        try container.encode(goDeclarerIndex, forKey: .goDeclarerIndex)
        try container.encode(gameResult, forKey: .gameResult)
        try container.encode(message, forKey: .message)
        try container.encode(isReplayMode, forKey: .isReplayMode)
        try container.encode(currentReplayIndex, forKey: .currentReplayIndex)
        try container.encode(isPaused, forKey: .isPaused)
        try container.encode(pendingMatchCard, forKey: .pendingMatchCard)
    }
    @Published var players: [Player]
    @Published var tableCards: [HwatuCard]
    @Published var drawPile: [HwatuCard]
    @Published var currentPlayerIndex: Int
    @Published var gamePhase: GamePhase
    @Published var turnStep: TurnStep
    
    // Animation States
    @Published var flyingCard: FlyingCard?
    @Published var matchEffect: MatchEffect?
    @Published var drawnCard: HwatuCard? // Card drawn from deck
    @Published var selectedHandCard: HwatuCard? // Card selected from hand
    @Published var pendingMatchCard: HwatuCard? // Card played/drawn waiting for match selection
    @Published var message: String = "Game Started"
    
    // Geometry IDs
    let tableCenterId = UUID()
    let drawPileId = UUID()
    
    // Game Status
    @Published var goDeclarerIndex: Int? = nil // Who declared Go last?
    @Published var gameResult: GameResult? = nil
    
    // Replay State
    @Published var isReplayMode: Bool = false
    @Published var currentReplayMoments: [ReplayMoment] = []
    @Published var currentReplayIndex: Int = 0
    
    // UI Control State
    @Published var isPaused: Bool = false
    
    func applyMoment(_ moment: ReplayMoment) {
        self.isPaused = false
        let s = moment.state
        self.players = s.players
        self.tableCards = s.tableCards
        self.drawPile = s.drawPile
        self.currentPlayerIndex = s.currentPlayerIndex
        self.gamePhase = s.gamePhase
        self.turnStep = s.turnStep
        self.goDeclarerIndex = s.goDeclarerIndex
        self.gameResult = s.gameResult
        self.message = "[Replay] \(moment.actionDescription) - \(s.message)"
    }
    
    // Helper to create a deep copy for snapshotting
    func snapshot() -> GameState {
        do {
            let data = try JSONEncoder().encode(self)
            return try JSONDecoder().decode(GameState.self, from: data)
        } catch {
            print("Failed to snapshot GameState: \(error)")
            return self // Fallback (should not happen with Codable)
        }
    }
    
    init() {
        // Initialize 3 players
        self.players = [
            Player(name: "You", isAI: false),
            Player(name: "AI 1", isAI: true),
            Player(name: "AI 2", isAI: true)
        ]
        self.tableCards = []
        self.drawPile = []
        self.currentPlayerIndex = 0
        self.gamePhase = .setup
        self.turnStep = .selectHandCard
        self.message = "Welcome to Go-Stop!"
    }
    
    var currentPlayer: Player {
        players[currentPlayerIndex]
    }
    
    @discardableResult
    func startNewGame() -> DeckValidationReport {
        isPaused = false
        isReplayMode = false
        currentReplayMoments = []
        currentReplayIndex = 0
        
        tableCards = []
        drawPile = []
        flyingCard = nil
        matchEffect = nil
        drawnCard = nil
        selectedHandCard = nil
        pendingMatchCard = nil
        goDeclarerIndex = nil
        gameResult = nil
        
        // Reset all players
        for i in 0..<players.count {
            players[i].handCards = []
            players[i].capturedCards = CapturedCards()
            players[i].score = 0
            players[i].goCount = 0
            players[i].lastGoScore = 0
            players[i].hasShake = false
            players[i].scoreBreakdown = []
        }
        
        // Create and validate deck
        let baseDeck = CardDeckFactory.createFullDeck()
        let validation = CardDeckFactory.validateDeck(baseDeck)
        guard validation.isValid else {
            gamePhase = .setup
            turnStep = .selectHandCard
            currentPlayerIndex = 0
            let firstIssue = validation.errors.first ?? "Unknown deck error"
            message = "Deck validation failed: \(firstIssue)"
            return validation
        }
        
        var deck = baseDeck
        deck.shuffle()
        
        // Deal cards
        gamePhase = .dealing
        
        // Deal 7 cards to each player
        for playerIndex in 0..<players.count {
            for _ in 0..<7 {
                if let card = deck.popLast() {
                    players[playerIndex].addToHand(card)
                }
            }
        }
        
        // Place 6 cards on table
        for _ in 0..<6 {
            if let card = deck.popLast() {
                tableCards.append(card)
            }
        }
        
        // Remaining cards become draw pile
        drawPile = deck
        
        // Start playing
        gamePhase = .playing
        turnStep = .selectHandCard
        currentPlayerIndex = 0
        message = "\(currentPlayer.name)'s turn"
        
        return validation
    }
    
    func getMatchingCards(for card: HwatuCard) -> [HwatuCard] {
        tableCards.filter { $0.month == card.month }
    }
    
    func nextPlayer() {
        currentPlayerIndex = (currentPlayerIndex + 1) % players.count
        turnStep = .selectHandCard
        selectedHandCard = nil
        drawnCard = nil
        message = "\(currentPlayer.name)'s turn"
    }
}

struct GameResult: Codable {
    let winnerIndex: Int
    let baseScore: Int
    let finalScore: Int
    let breakdown: [String] // Score breakdown descriptions
}

// MARK: - Replay Models
// These are included in all targets to ensure GameState can reference them.

struct ReplayMoment: Codable, Identifiable {
    let id: UUID
    let state: GameState
    let timestamp: Date
    let actionDescription: String
    
    init(state: GameState, actionDescription: String = "") {
        self.id = UUID()
        self.state = state
        self.timestamp = Date()
        self.actionDescription = actionDescription
    }
}

struct ReplaySession: Codable, Identifiable {
    let id: UUID
    let date: Date
    let moments: [ReplayMoment]
    let winnerName: String?
    
    var fileName: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        return "replay_\(formatter.string(from: date)).json"
    }
}

struct ReplaySessionMetadata: Identifiable {
    let id: String
    let date: Date
    let fileName: String
}

// MARK: - Replay Manager
class ReplayManager: ObservableObject {
    static let shared = ReplayManager()
    private let maxReplays = 5
    
    private var fileManager = FileManager.default
    private var baseDir: URL {
        #if os(iOS)
        return fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Replays")
        #else
        // For macOS/CLI, use a local folder or temporary directory
        return fileManager.temporaryDirectory.appendingPathComponent("Replays")
        #endif
    }
    
    init() {
        try? fileManager.createDirectory(at: baseDir, withIntermediateDirectories: true)
    }
    
    func save(moments: [ReplayMoment], winner: String?) {
        let session = ReplaySession(id: UUID(), date: Date(), moments: moments, winnerName: winner)
        
        do {
            let data = try JSONEncoder().encode(session)
            let fileURL = baseDir.appendingPathComponent(session.fileName)
            try data.write(to: fileURL)
            
            cleanUpOldReplays()
        } catch {
            print("Failed to save replay: \(error)")
        }
    }
    
    func listReplays() -> [ReplaySessionMetadata] {
        guard let files = try? fileManager.contentsOfDirectory(at: baseDir, includingPropertiesForKeys: [.creationDateKey]) else {
            return []
        }
        
        return files.compactMap { url in
            guard url.pathExtension == "json" else { return nil }
            let name = url.lastPathComponent
            let date = dateFromFilename(name) ?? Date()
            return ReplaySessionMetadata(id: name, date: date, fileName: name)
        }.sorted { $0.date > $1.date }
    }
    
    func load(fileName: String) -> ReplaySession? {
        let fileURL = baseDir.appendingPathComponent(fileName)
        do {
            let data = try Data(contentsOf: fileURL)
            return try JSONDecoder().decode(ReplaySession.self, from: data)
        } catch {
            print("Failed to load replay: \(error)")
            return nil
        }
    }
    
    private func cleanUpOldReplays() {
        guard let files = try? fileManager.contentsOfDirectory(at: baseDir, includingPropertiesForKeys: [.creationDateKey]) else {
            return
        }
        
        let sortedFiles = files.sorted { url1, url2 in
            let date1 = (try? url1.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? Date.distantPast
            let date2 = (try? url2.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? Date.distantPast
            return date1 > date2
        }
        
        if sortedFiles.count > maxReplays {
            for i in maxReplays..<sortedFiles.count {
                try? fileManager.removeItem(at: sortedFiles[i])
            }
        }
    }
    
    private func dateFromFilename(_ name: String) -> Date? {
        let parts = name.replacingOccurrences(of: "replay_", with: "").replacingOccurrences(of: ".json", with: "").split(separator: "_")
        guard parts.count == 2 else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        return formatter.date(from: String(parts[0] + "_" + parts[1]))
    }
}
