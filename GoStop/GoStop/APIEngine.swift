import Foundation

// MARK: - API Models
struct APICommand: Codable {
    let action: String
    let cardId: UUID?
    let tableCardId: UUID?
    
    init(action: String, cardId: UUID? = nil, tableCardId: UUID? = nil) {
        self.action = action
        self.cardId = cardId
        self.tableCardId = tableCardId
    }
}

struct APIResponse: Codable {
    let status: String
    let message: String?
    let state: GameState?
    let error: String?
    let deckValidation: DeckValidationReport?
    let recentLogs: [String]?
    
    init(
        status: String,
        message: String? = nil,
        state: GameState? = nil,
        error: String? = nil,
        deckValidation: DeckValidationReport? = nil,
        recentLogs: [String]? = nil
    ) {
        self.status = status
        self.message = message
        self.state = state
        self.error = error
        self.deckValidation = deckValidation
        self.recentLogs = recentLogs
    }
}

// MARK: - API Handler
class APIEngine {
    private let gameState: GameState
    private let gameEngine: GameEngine
    
    init(gameState: GameState, gameEngine: GameEngine) {
        self.gameState = gameState
        self.gameEngine = gameEngine
    }
    
    private var stateContext: String {
        "phase=\(gameState.gamePhase.rawValue) step=\(gameState.turnStep.rawValue) currentPlayer=\(gameState.currentPlayerIndex) paused=\(gameState.isPaused)"
    }
    
    private func commandSummary(_ cmd: APICommand) -> String {
        var fields = ["action=\(cmd.action)"]
        if let cardId = cmd.cardId {
            fields.append("cardId=\(cardId)")
        }
        if let tableCardId = cmd.tableCardId {
            fields.append("tableCardId=\(tableCardId)")
        }
        return fields.joined(separator: " ")
    }
    
    private func reject(_ action: String, _ reason: String) -> APIResponse {
        GameDebugLogger.shared.log(category: "REJECT", message: "API \(action): \(reason)", context: stateContext)
        return APIResponse(status: "error", state: gameState, error: reason)
    }
    
    private func accept(_ action: String, message: String? = nil) -> APIResponse {
        GameDebugLogger.shared.log(category: "CMD", message: "API \(action) accepted", context: stateContext)
        return APIResponse(status: "ok", message: message ?? gameState.message, state: gameState)
    }
    
    func handleCommand(_ cmd: APICommand) -> APIResponse {
        if cmd.action != "state" {
            GameDebugLogger.shared.log(category: "CMD", message: "Received \(commandSummary(cmd))", context: stateContext)
        }
        
        switch cmd.action {
        case "start":
            guard gameState.gamePhase == .setup || gameState.gamePhase == .gameOver else {
                return reject("start", "start is only valid in setup or gameOver phase")
            }
            gameEngine.startNewGame()
            if gameState.gamePhase == .setup, gameState.message.hasPrefix("Deck validation failed") {
                return reject("start", gameState.message)
            }
            return accept("start")
            
        case "play":
            guard gameState.gamePhase == .playing else {
                return reject("play", "play is only valid in playing phase")
            }
            guard !gameState.isPaused else {
                return reject("play", "Game is paused")
            }
            guard gameState.currentPlayerIndex == 0 else {
                return reject("play", "play is only valid on player's turn")
            }
            guard let cardId = cmd.cardId else {
                return reject("play", "Missing cardId")
            }
            guard gameState.turnStep == .selectHandCard else {
                return reject("play", "play is only valid during selectHandCard")
            }
            // Check current player's hand
            if let card = gameState.currentPlayer.handCards.first(where: { $0.id == cardId }) {
                gameEngine.playHandCard(card)
                return accept("play")
            } else {
                return reject("play", "Card not found in hand")
            }
            
        case "select":
            guard gameState.gamePhase == .playing else {
                return reject("select", "select is only valid in playing phase")
            }
            guard !gameState.isPaused else {
                return reject("select", "Game is paused")
            }
            guard gameState.currentPlayerIndex == 0 else {
                return reject("select", "select is only valid on player's turn")
            }
            guard let cardId = cmd.tableCardId else {
                return reject("select", "Missing tableCardId")
            }
            guard gameState.turnStep == .matchHandCard else {
                return reject("select", "select is only valid during matchHandCard")
            }
            guard let pendingCard = gameState.pendingMatchCard ?? gameState.selectedHandCard else {
                return reject("select", "No pending card to match")
            }
            guard let card = gameState.tableCards.first(where: { $0.id == cardId }) else {
                return reject("select", "Card not found on table")
            }
            guard card.month == pendingCard.month else {
                return reject("select", "Selected card month does not match pending card")
            }
            gameEngine.selectTableCardForMatch(card)
            return accept("select")
            
        case "go":
            guard gameState.gamePhase == .playing else {
                return reject("go", "go is only valid in playing phase")
            }
            guard !gameState.isPaused else {
                return reject("go", "Game is paused")
            }
            guard gameState.currentPlayerIndex == 0 else {
                return reject("go", "go is only valid on player's turn")
            }
            guard gameState.turnStep == .decision else {
                return reject("go", "go is only valid during decision step")
            }
            gameEngine.declareGo()
            return accept("go")
            
        case "stop":
            guard gameState.gamePhase == .playing else {
                return reject("stop", "stop is only valid in playing phase")
            }
            guard !gameState.isPaused else {
                return reject("stop", "Game is paused")
            }
            guard gameState.currentPlayerIndex == 0 else {
                return reject("stop", "stop is only valid on player's turn")
            }
            guard gameState.turnStep == .decision else {
                return reject("stop", "stop is only valid during decision step")
            }
            gameEngine.declareStop()
            return accept("stop")
        
        case "pause":
            guard !gameState.isPaused else {
                return reject("pause", "Game is already paused")
            }
            guard !gameState.isReplayMode else {
                return reject("pause", "pause is not available during replay")
            }
            guard gameState.gamePhase == .playing || gameState.gamePhase == .dealing || gameState.gamePhase == .scoring else {
                return reject("pause", "pause is only valid during an active game")
            }
            gameEngine.pauseGame()
            return accept("pause")
        
        case "resume":
            guard gameState.isPaused else {
                return reject("resume", "Game is not paused")
            }
            gameEngine.resumeGame()
            return accept("resume")
        
        case "quit":
            guard gameState.gamePhase != .setup || gameState.isReplayMode || gameState.isPaused else {
                return reject("quit", "Already in setup")
            }
            gameEngine.quitToMenu()
            return accept("quit")
        
        case "help":
            let helpSummary = [
                "Scoring Summary:",
                "- Brights: 3/4/5 => 3(or2)/4/15",
                "- Godori: +5",
                "- Animal 5+: +count-4",
                "- Ribbon 5+: +count-4",
                "- Red/Blue/Green ribbon set: +3 each",
                "- Junk value 10+: +value-9",
                "- Go bonus and Bak multipliers apply on final settlement"
            ].joined(separator: " ")
            return accept("help", message: helpSummary)
        
        case "validateDeck":
            let report = CardDeckFactory.validateFullDeckDefinition()
            if report.isValid {
                GameDebugLogger.shared.log(category: "CMD", message: "validateDeck passed", context: stateContext)
                return APIResponse(
                    status: "ok",
                    message: "Deck validation passed",
                    state: gameState,
                    deckValidation: report
                )
            }
            GameDebugLogger.shared.log(category: "ERROR", message: "validateDeck failed: \(report.errors.joined(separator: " | "))", context: stateContext)
            return APIResponse(
                status: "error",
                message: "Deck validation failed",
                state: gameState,
                error: report.errors.joined(separator: " | "),
                deckValidation: report
            )
        
        case "logs":
            return APIResponse(
                status: "ok",
                message: "logFilePath=\(GameDebugLogger.shared.logFilePath)",
                state: gameState,
                recentLogs: GameDebugLogger.shared.recentLogs(limit: 200)
            )
            
        case "state":
            return APIResponse(status: "ok", message: gameState.message, state: gameState)
            
        default:
            return reject(cmd.action, "Unknown action: \(cmd.action)")
        }
    }
}
