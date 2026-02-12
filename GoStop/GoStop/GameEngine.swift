//
//  GameEngine.swift
//  GoStop
//
//  Created on 2026-02-08.
//

import Foundation
#if !IS_CLI
import SwiftUI
#endif

final class GameDebugLogger {
    static let shared = GameDebugLogger()
    
    private let queue = DispatchQueue(label: "com.gostop.debug.logger")
    private let maxInMemoryEntries = 4000
    private var entries: [String] = []
    private let fileURL: URL
    private static let formatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
    
    private init() {
        let fileManager = FileManager.default
        let baseURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        self.fileURL = baseURL.appendingPathComponent("gostop_engine_debug.log")
        ensureFileExists()
    }
    
    var logFilePath: String {
        fileURL.path
    }
    
    func resetSession(reason: String) {
        append(line: "========== SESSION RESET: \(reason) ==========")
    }
    
    func log(category: String, message: String, context: String? = nil) {
        var line = "[\(Self.formatter.string(from: Date()))] [\(category)] \(message)"
        if let context, !context.isEmpty {
            line += " | \(context)"
        }
        append(line: line)
    }
    
    func recentLogs(limit: Int = 200) -> [String] {
        queue.sync {
            guard limit > 0 else { return [] }
            if entries.count <= limit {
                return entries
            }
            return Array(entries.suffix(limit))
        }
    }
    
    private func ensureFileExists() {
        queue.sync {
            let manager = FileManager.default
            if !manager.fileExists(atPath: fileURL.path) {
                manager.createFile(atPath: fileURL.path, contents: nil)
            }
        }
    }
    
    private func append(line: String) {
        queue.sync {
            entries.append(line)
            if entries.count > maxInMemoryEntries {
                entries.removeFirst(entries.count - maxInMemoryEntries)
            }
            
            guard let data = (line + "\n").data(using: .utf8) else { return }
            let manager = FileManager.default
            if !manager.fileExists(atPath: fileURL.path) {
                manager.createFile(atPath: fileURL.path, contents: nil)
            }
            
            guard let handle = FileHandle(forWritingAtPath: fileURL.path) else { return }
            handle.seekToEndOfFile()
            handle.write(data)
            handle.closeFile()
        }
    }
}

class GameEngine: ObservableObject {
    @Published var gameState: GameState
    private var pausedActionQueue: [() -> Void] = []
    private var actionSessionToken = UUID()
    private var messageBeforePause: String?
    
    init(gameState: GameState) {
        self.gameState = gameState
        GameDebugLogger.shared.log(category: "ENGINE", message: "GameEngine initialized", context: stateContext)
    }
    
    private var stateContext: String {
        "phase=\(gameState.gamePhase.rawValue) step=\(gameState.turnStep.rawValue) currentPlayer=\(gameState.currentPlayerIndex) paused=\(gameState.isPaused)"
    }
    
    private func logEvent(_ category: String, _ message: String) {
        GameDebugLogger.shared.log(category: category, message: message, context: stateContext)
    }
    
    // MARK: - CLI Compatibility Helper
    private func invalidateScheduledActions() {
        actionSessionToken = UUID()
        pausedActionQueue.removeAll()
    }
    
    private func runOrQueue(action: @escaping () -> Void, token: UUID) {
        guard token == actionSessionToken else { return }
        if gameState.isPaused {
            pausedActionQueue.append(action)
            return
        }
        action()
    }
    
    private func execute(after delay: Double, block: @escaping () -> Void) {
        let token = actionSessionToken
        #if IS_CLI
        runOrQueue(action: block, token: token)
        #else
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            self?.runOrQueue(action: block, token: token)
        }
        #endif
    }
    
    func pauseGame() {
        guard !gameState.isPaused else {
            logEvent("REJECT", "pauseGame rejected: already paused")
            return
        }
        guard gameState.gamePhase == .playing || gameState.gamePhase == .scoring || gameState.gamePhase == .dealing else {
            logEvent("REJECT", "pauseGame rejected: invalid phase \(gameState.gamePhase.rawValue)")
            return
        }
        guard !gameState.isReplayMode else {
            logEvent("REJECT", "pauseGame rejected: replay mode")
            return
        }
        
        messageBeforePause = gameState.message
        gameState.isPaused = true
        gameState.message = "Game Paused"
        logEvent("ACTION", "pauseGame accepted")
    }
    
    func resumeGame() {
        guard gameState.isPaused else {
            logEvent("REJECT", "resumeGame rejected: not paused")
            return
        }
        gameState.isPaused = false
        if gameState.message == "Game Paused", let prev = messageBeforePause {
            gameState.message = prev
        }
        logEvent("ACTION", "resumeGame accepted")
        
        let queued = pausedActionQueue
        pausedActionQueue.removeAll()
        queued.forEach { $0() }
    }
    
    func togglePause() {
        logEvent("ACTION", "togglePause requested")
        if gameState.isPaused {
            resumeGame()
        } else {
            pauseGame()
        }
    }
    
    func quitToMenu() {
        logEvent("ACTION", "quitToMenu accepted")
        invalidateScheduledActions()
        gameState.isPaused = false
        gameState.isReplayMode = false
        gameState.currentReplayMoments = []
        gameState.currentReplayIndex = 0
        gameState.pendingMatchCard = nil
        gameState.selectedHandCard = nil
        gameState.drawnCard = nil
        gameState.matchEffect = nil
        animatingPlayedCard = nil
        animationTargetID = nil
        gameState.gamePhase = .setup
        gameState.turnStep = .selectHandCard
        gameState.message = "Welcome to Go-Stop!"
    }

    // MARK: - Replay Capture
    
    func captureMoment(description: String) {
        let snapshot = gameState.snapshot()
        let moment = ReplayMoment(state: snapshot, actionDescription: description)
        gameState.currentReplayMoments.append(moment)
    }
    
    func saveReplay(winner: String?) {
        ReplayManager.shared.save(moments: gameState.currentReplayMoments, winner: winner)
    }
    
    func loadReplay(session: ReplaySession) {
        gameState.isReplayMode = true
        gameState.currentReplayMoments = session.moments
        gameState.currentReplayIndex = 0
        if let first = session.moments.first {
            gameState.applyMoment(first)
        }
    }
    
    func stepForward() {
        guard gameState.isReplayMode else { return }
        guard gameState.currentReplayIndex < gameState.currentReplayMoments.count - 1 else { return }
        
        gameState.currentReplayIndex += 1
        let moment = gameState.currentReplayMoments[gameState.currentReplayIndex]
        gameState.applyMoment(moment)
    }
    
    func stepBackward() {
        guard gameState.isReplayMode else { return }
        guard gameState.currentReplayIndex > 0 else { return }
        
        gameState.currentReplayIndex -= 1
        let moment = gameState.currentReplayMoments[gameState.currentReplayIndex]
        gameState.applyMoment(moment)
    }
    
    func exitReplay() {
        invalidateScheduledActions()
        gameState.isReplayMode = false
        gameState.currentReplayMoments = []
        gameState.currentReplayIndex = 0
        gameState.gamePhase = .setup
        gameState.isPaused = false
    }
    
    // MARK: - Animation State
    @Published var animatingPlayedCard: HwatuCard?
    @Published var animationTargetID: UUID? // Target geometry ID for flight
    @Published var targetTableCard: HwatuCard? // For match highlighting
    
    // MARK: - Player Actions
    
    func playHandCard(_ card: HwatuCard) {
        guard gameState.gamePhase == .playing else {
            logEvent("REJECT", "playHandCard rejected: invalid phase \(gameState.gamePhase.rawValue)")
            return
        }
        guard gameState.turnStep == .selectHandCard else {
            logEvent("REJECT", "playHandCard rejected: invalid step \(gameState.turnStep.rawValue)")
            return
        }
        guard !gameState.isPaused else {
            logEvent("REJECT", "playHandCard rejected: game is paused")
            return
        }
        guard gameState.currentPlayer.handCards.contains(card) else {
            logEvent("REJECT", "playHandCard rejected: card not in current player's hand (\(card.id))")
            return
        }
        
        let matches = gameState.getMatchingCards(for: card)
        logEvent("ACTION", "playHandCard accepted cardId=\(card.id) month=\(card.month.rawValue) matches=\(matches.count)")
        
        self.animatingPlayedCard = card
        self.animationTargetID = card.id
        
        gameState.players[gameState.currentPlayerIndex].removeFromHand(card)
        
        self.execute(after: 0.05) {
            #if !IS_CLI
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                if let target = matches.first {
                    self.animationTargetID = target.id
                } else {
                    self.animationTargetID = self.gameState.tableCenterId
                }
            }
            #else
            if let target = matches.first {
                self.animationTargetID = target.id
            } else {
                self.animationTargetID = self.gameState.tableCenterId
            }
            #endif
        }
        
        self.execute(after: 0.55) {
            if matches.isEmpty {
                #if !IS_CLI
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                    self.animatingPlayedCard = nil
                    self.gameState.tableCards.append(card)
                    self.gameState.message = "No match"
                }
                #else
                self.animatingPlayedCard = nil
                self.gameState.tableCards.append(card)
                self.gameState.message = "No match"
                #endif
                
                self.execute(after: 0.5) {
                    self.gameState.turnStep = .drawCard
                    self.drawAndMatchCard(playedCard: card, matchCount: 0)
                }
            } else if matches.count == 1 {
                let target = matches.first!
                
                 self.gameState.matchEffect = MatchEffect(card: target, type: .match)
                 
                 #if !IS_CLI
                 withAnimation {
                     self.animatingPlayedCard = nil 
                 }
                 
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                     self.captureCards([card, target], for: self.gameState.currentPlayerIndex)
                     self.gameState.message = "Matched!"
                }
                #else
                self.animatingPlayedCard = nil
                self.captureCards([card, target], for: self.gameState.currentPlayerIndex)
                self.gameState.message = "Matched!"
                #endif
                
                self.execute(after: 0.8) {
                    self.gameState.matchEffect = nil
                }
                
                self.execute(after: 0.6) {
                     self.gameState.turnStep = .drawCard
                     self.drawAndMatchCard(playedCard: card, matchCount: 1)
                }
            } else {
                if self.gameState.currentPlayer.isAI, let chosenMatch = matches.randomElement() {
                    self.gameState.message = "\(self.gameState.currentPlayer.name) is choosing..."
                    
                    self.execute(after: 0.12) {
                        #if !IS_CLI
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                            self.animationTargetID = chosenMatch.id
                        }
                        #else
                        self.animationTargetID = chosenMatch.id
                        #endif
                    }
                    
                    self.execute(after: 0.48) {
                        self.gameState.matchEffect = MatchEffect(card: chosenMatch, type: .match)
                        #if !IS_CLI
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.65)) {
                            self.animatingPlayedCard = nil
                            self.captureCards([card, chosenMatch], for: self.gameState.currentPlayerIndex)
                            self.gameState.message = "Matched!"
                        }
                        SoundManager.shared.play(.match)
                        #else
                        self.animatingPlayedCard = nil
                        self.captureCards([card, chosenMatch], for: self.gameState.currentPlayerIndex)
                        self.gameState.message = "Matched!"
                        #endif
                        
                        self.execute(after: 0.7) {
                            self.gameState.matchEffect = nil
                        }
                        
                        self.execute(after: 0.45) {
                            self.gameState.turnStep = .drawCard
                            self.drawAndMatchCard(playedCard: card, matchCount: 1)
                        }
                    }
                } else {
                    #if !IS_CLI
                    withAnimation {
                        self.animatingPlayedCard = nil
                        self.gameState.tableCards.append(card)
                    }
                    #else
                    self.animatingPlayedCard = nil
                    self.gameState.tableCards.append(card)
                    #endif
                    
                    self.gameState.message = "Choose a matching card"
                    self.gameState.turnStep = .matchHandCard
                    self.gameState.pendingMatchCard = card
                    self.animationTargetID = nil
                }
            }
        }
    }
    
    func selectTableCardForMatch(_ tableCard: HwatuCard) {
        guard gameState.turnStep == .matchHandCard else {
            logEvent("REJECT", "selectTableCardForMatch rejected: invalid step \(gameState.turnStep.rawValue)")
            return
        }
        guard !gameState.isPaused else {
            logEvent("REJECT", "selectTableCardForMatch rejected: game is paused")
            return
        }
        guard let playedCard = gameState.pendingMatchCard ?? gameState.selectedHandCard else {
            logEvent("REJECT", "selectTableCardForMatch rejected: no pending played card")
            return
        }
        guard tableCard.month == playedCard.month else {
            logEvent("REJECT", "selectTableCardForMatch rejected: month mismatch pending=\(playedCard.month.rawValue) selected=\(tableCard.month.rawValue)")
            return
        }
        logEvent("ACTION", "selectTableCardForMatch accepted tableCardId=\(tableCard.id) month=\(tableCard.month.rawValue)")
        
        self.gameState.matchEffect = MatchEffect(card: tableCard, type: .match)
        
        #if !IS_CLI
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
            captureCards([playedCard, tableCard], for: gameState.currentPlayerIndex)
            gameState.message = "Matched! Captured 2 cards."
            gameState.turnStep = .drawCard
            gameState.pendingMatchCard = nil
        }
        #else
        captureCards([playedCard, tableCard], for: gameState.currentPlayerIndex)
        gameState.message = "Matched! Captured 2 cards."
        gameState.turnStep = .drawCard
        gameState.pendingMatchCard = nil
        #endif
        
        self.execute(after: 1.0) {
            self.gameState.matchEffect = nil
        }
        
        self.execute(after: 0.6) {
            self.drawAndMatchCard(playedCard: playedCard, matchCount: 1)
        }
    }
    
    func startNewGame() {
        GameDebugLogger.shared.resetSession(reason: "startNewGame")
        logEvent("ACTION", "startNewGame requested")
        invalidateScheduledActions()
        gameState.isPaused = false
        gameState.currentReplayMoments = []
        let validation = gameState.startNewGame()
        guard validation.isValid else {
            logEvent("ERROR", "Deck validation failed on start: \(validation.errors.joined(separator: " | "))")
            return
        }
        logEvent("ENGINE", "Deck validation passed. totalCards=\(validation.totalCardCount)")
        
        #if !IS_CLI
        SoundManager.shared.play(.start)
        #endif
        captureMoment(description: "Game Started")
        logEvent("ENGINE", "Game state initialized for new round")
        
        if checkOpeningConditions() {
            logEvent("ENGINE", "Opening condition triggered re-start or instant-win flow")
            return
        }
    }
    
    private func checkOpeningConditions() -> Bool {
        let tableGroups = Dictionary(grouping: gameState.tableCards, by: { $0.month })
        for (_, cards) in tableGroups {
            if cards.count == 4 {
                gameState.message = "Table has 4 identical cards! Reshuffling..."
                self.execute(after: 2.0) {
                    self.startNewGame()
                }
                return true
            }
        }
        
        for (index, player) in gameState.players.enumerated() {
            let handGroups = Dictionary(grouping: player.handCards, by: { $0.month })
            for (_, cards) in handGroups {
                if cards.count == 4 {
                    gameState.message = "\(player.name) has Chongtong! Instant Win."
                    var winner = gameState.players[index]
                    winner.score = 10 
                    gameState.players[index] = winner
                    
                    endGame(winnerIndex: index)
                    return true
                }
            }
        }
        
        for player in gameState.players {
            let handGroups = Dictionary(grouping: player.handCards, by: { $0.month })
            for (_, cards) in handGroups {
                if cards.count == 3 {
                    // Log potential shake
                }
            }
        }
        
        return false
    }
    
    private func captureCards(_ cards: [HwatuCard], for playerIndex: Int) {
        var uniqueCards: [HwatuCard] = []
        var seenIds = Set<UUID>()
        
        for card in cards {
            if !seenIds.contains(card.id) {
                uniqueCards.append(card)
                seenIds.insert(card.id)
            }
        }
        
        for card in uniqueCards {
            if let index = gameState.tableCards.firstIndex(where: { $0.id == card.id }) {
                gameState.tableCards.remove(at: index)
            }
            gameState.players[playerIndex].capture(card)
        }
    }
    
    private func stealJunk(to winnerIndex: Int, count: Int = 1) {
        for i in 0..<gameState.players.count {
            if i == winnerIndex { continue }
            let stolen = gameState.players[i].popJunk(count: count)
            if !stolen.isEmpty {
                gameState.players[winnerIndex].captureMultiple(stolen)
            }
        }
        gameState.message += " (Stole Junk!)"
    }
    
    private func nextTurn() {
        guard !gameState.isPaused else {
            logEvent("REJECT", "nextTurn deferred: game is paused")
            return
        }
        if gameState.drawPile.isEmpty {
            logEvent("ENGINE", "nextTurn detected empty draw pile -> endGame")
            endGame()
            return
        }
        
        gameState.nextPlayer()
        logEvent("ENGINE", "Turn advanced to player index \(gameState.currentPlayerIndex)")
        
        if gameState.currentPlayer.isAI {
            self.execute(after: 1.0) {
                self.playAITurn()
            }
        }
    }
    
    private func drawAndMatchCard(playedCard: HwatuCard? = nil, matchCount: Int = 0) {
        guard !gameState.isPaused else { return }
        guard !gameState.drawPile.isEmpty else {
            endGame()
            return
        }
        
        let drawnCard = gameState.drawPile.removeLast()
        gameState.message = "Drew: \(drawnCard.month.englishName)"
        
        self.animatingPlayedCard = drawnCard
        self.animationTargetID = gameState.drawPileId
        
        self.execute(after: 0.1) {
            let matches = self.gameState.getMatchingCards(for: drawnCard)
            
            #if !IS_CLI
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                if let firstMatch = matches.first {
                    self.animationTargetID = firstMatch.id
                } else {
                    self.animationTargetID = self.gameState.tableCenterId
                }
            }
            #else
            if let firstMatch = matches.first {
                self.animationTargetID = firstMatch.id
            } else {
                self.animationTargetID = self.gameState.tableCenterId
            }
            #endif
            
            self.execute(after: 0.5) {
                var isSpecialEvent = false
                
                if let played = playedCard, matchCount == 0, drawnCard.month == played.month {
                    isSpecialEvent = true
                    self.gameState.matchEffect = MatchEffect(card: played, type: .boom)
                    self.animatingPlayedCard = nil
                    self.stealJunk(to: self.gameState.currentPlayerIndex)
                    self.gameState.message = "KISS! (Jjok) 💋 Steal 1 Junk."
                }
                
                if let played = playedCard, matchCount == 2, drawnCard.month == played.month {
                    isSpecialEvent = true
                    self.gameState.matchEffect = MatchEffect(card: played, type: .dadak)
                    self.animatingPlayedCard = nil
                    self.stealJunk(to: self.gameState.currentPlayerIndex)
                    self.gameState.message = "DADAK! ✨ Steal 1 Junk."
                }
                
                if matches.isEmpty {
                    self.animatingPlayedCard = nil
                    self.gameState.tableCards.append(drawnCard)
                    if !isSpecialEvent { 
                        self.gameState.message = "No match." 
                        #if !IS_CLI
                        SoundManager.shared.play(.stick)
                        #endif
                    }
                } else {
                    let firstMatch = matches.first!
                    if !isSpecialEvent {
                         self.gameState.matchEffect = MatchEffect(card: firstMatch, type: .match)
                         #if !IS_CLI
                         SoundManager.shared.play(.match)
                         #endif
                    }
                    
                    self.animatingPlayedCard = nil
                    self.captureCards([drawnCard] + matches, for: self.gameState.currentPlayerIndex)
                    
                    if !isSpecialEvent {
                         self.gameState.message = "Matched!"
                    }
                }
                
                self.completeTurn()
            }
        }
    }
    
    private func completeTurn() {
        self.execute(after: 0.8) {
            self.gameState.matchEffect = nil
        }
        
        self.execute(after: 1.0) {
            self.calculateScores()
            self.captureMoment(description: "\(self.gameState.currentPlayer.name) Turn End")
            self.checkGoStopCondition()
        }
    }
    
    private func checkGoStopCondition() {
        let player = gameState.currentPlayer
        let shouldAsk = player.score >= 3 && player.score > player.lastGoScore
        
        if shouldAsk {
           if player.isAI {
               evaluateAIGoStop()
           } else {
               #if !IS_CLI
               SoundManager.shared.play(.start)
               #endif
               gameState.message = "Go or Stop?"
               gameState.turnStep = .decision
           }
        } else {
            nextTurn()
        }
    }
    
    func declareGo() {
        guard !gameState.isPaused else {
            logEvent("REJECT", "declareGo rejected: game is paused")
            return
        }
        guard gameState.gamePhase == .playing else {
            logEvent("REJECT", "declareGo rejected: invalid phase \(gameState.gamePhase.rawValue)")
            return
        }
        guard gameState.turnStep == .decision else {
            logEvent("REJECT", "declareGo rejected: invalid step \(gameState.turnStep.rawValue)")
            return
        }
        #if !IS_CLI
        SoundManager.shared.play(.go)
        #endif
        
        var player = gameState.currentPlayer
        player.goCount += 1
        player.lastGoScore = player.score
        gameState.goDeclarerIndex = gameState.currentPlayerIndex
        gameState.players[gameState.currentPlayerIndex] = player
        gameState.message = "GO! (\(player.goCount) Go)"
        logEvent("ACTION", "declareGo accepted by \(player.name), goCount=\(player.goCount)")
        captureMoment(description: "\(player.name) declared GO")
        nextTurn()
    }
    
    func declareStop() {
        guard !gameState.isPaused else {
            logEvent("REJECT", "declareStop rejected: game is paused")
            return
        }
        guard gameState.gamePhase == .playing else {
            logEvent("REJECT", "declareStop rejected: invalid phase \(gameState.gamePhase.rawValue)")
            return
        }
        guard gameState.turnStep == .decision else {
            logEvent("REJECT", "declareStop rejected: invalid step \(gameState.turnStep.rawValue)")
            return
        }
        #if !IS_CLI
        SoundManager.shared.play(.stop)
        #endif
        logEvent("ACTION", "declareStop accepted by \(gameState.currentPlayer.name)")
        captureMoment(description: "\(gameState.currentPlayer.name) declared STOP")
        endGame(winnerIndex: gameState.currentPlayerIndex)
    }
    
    private func evaluateAIGoStop() {
        let player = gameState.currentPlayer
        if player.score >= 5 {
             endGame(winnerIndex: gameState.currentPlayerIndex)
        } else {
             var updatedPlayer = player
             updatedPlayer.goCount += 1
             updatedPlayer.lastGoScore = updatedPlayer.score
             gameState.players[gameState.currentPlayerIndex] = updatedPlayer
             gameState.goDeclarerIndex = gameState.currentPlayerIndex
             gameState.message = "AI GO! (\(updatedPlayer.goCount) Go)"
             nextTurn()
        }
    }
    
    private func playAITurn() {
        guard gameState.currentPlayer.isAI else { return }
        guard !gameState.isPaused else {
            logEvent("REJECT", "playAITurn deferred: game is paused")
            return
        }
        let player = gameState.currentPlayer
        guard !player.handCards.isEmpty else {
            logEvent("ENGINE", "AI hand empty, advancing turn")
            nextTurn()
            return
        }
        
        let randomCard = player.handCards.randomElement()!
        gameState.message = "\(player.name) is thinking..."
        
        self.execute(after: 0.9) {
            self.playHandCard(randomCard)
        }
    }
    
    private func endGame(winnerIndex: Int? = nil) {
        logEvent("ENGINE", "endGame invoked winnerIndex=\(winnerIndex.map(String.init) ?? "nil")")
        gameState.gamePhase = .scoring
        gameState.turnStep = .turnComplete
        calculateScores()
        
        var winnerName: String? = nil
        if let winnerIdx = winnerIndex {
            calculateFinalSettlement(winnerIndex: winnerIdx)
            winnerName = gameState.players[winnerIdx].name
            
            #if !IS_CLI
            if winnerIdx == 0 {
                SoundManager.shared.play(.win)
            } else {
                SoundManager.shared.play(.lose)
            }
            #endif
        } else {
            gameState.message = "No winner (Nagari)"
            gameState.gameResult = nil
            #if !IS_CLI
            SoundManager.shared.play(.stop)
            #endif
        }
        
        captureMoment(description: "Game Over")
        saveReplay(winner: winnerName)
        
        self.execute(after: 3.0) {
            self.gameState.gamePhase = .gameOver
            self.logEvent("ENGINE", "Game phase transitioned to gameOver")
        }
    }
    
    private func calculateFinalSettlement(winnerIndex: Int) {
        let winner = gameState.players[winnerIndex]
        var finalScore = winner.score
        var breakdown: [String] = ["Base Score: \(finalScore)"]
        
        if winner.goCount == 1 {
            finalScore += 1 
            breakdown.append("1 Go (+1 pt)")
        } else if winner.goCount == 2 {
            finalScore += 2
            breakdown.append("2 Go (+2 pt)")
        } else if winner.goCount >= 3 {
             let multiplier = NSDecimalNumber(decimal: pow(2, winner.goCount - 2)).intValue
             finalScore *= multiplier
             breakdown.append("\(winner.goCount) Go (x\(multiplier))")
        }
        
        if winner.hasShake {
            finalScore *= 2
            breakdown.append("Shake (x2)")
        }
        
        let winnerCaptured = winner.capturedCards
        for i in 0..<gameState.players.count {
            if i == winnerIndex { continue }
            let loser = gameState.players[i]
            let loserCaptured = loser.capturedCards
            
            let winnerHasJunkPoints = winnerCaptured.junkCount >= 10
            if winnerHasJunkPoints && loserCaptured.junks.count > 0 && loserCaptured.junkCount < 5 { // Fixed to 5 for 3-player
                finalScore *= 2
                breakdown.append("\(loser.name) PiBak (x2)")
            }
            
            let winnerHasBrightPoints = winnerCaptured.brightCount >= 3
            if winnerHasBrightPoints && loserCaptured.brightCount == 0 {
                finalScore *= 2
                breakdown.append("\(loser.name) GwangBak (x2)")
            }
        }
        
        gameState.gameResult = GameResult(
            winnerIndex: winnerIndex,
            baseScore: winner.score,
            finalScore: finalScore,
            breakdown: breakdown
        )
        
        gameState.message = "\(winner.name) Wins! Score: \(finalScore)"
    }
    
    private func calculateScores() {
        for i in 0..<gameState.players.count {
            var score = 0
            var breakdown: [String] = []
            let captured = gameState.players[i].capturedCards
            
            let brightCount = captured.brightCount
            if brightCount == 5 {
                score += 15
                breakdown.append("5 Brights (15 pts)")
            } else if brightCount == 4 {
                score += 4
                breakdown.append("4 Brights (4 pts)")
            } else if brightCount == 3 {
                let hasRainBright = captured.brights.contains(where: { $0.month == .december })
                if hasRainBright {
                    score += 2
                    breakdown.append("3 Brights w/ Rain (2 pts)")
                } else {
                    score += 3
                    breakdown.append("3 Brights (3 pts)")
                }
            }
            
            if captured.hasGodori {
                score += 5
                breakdown.append("Godori (5 pts)")
            }
            
            let animalCount = captured.animalCount
            if animalCount >= 5 {
                let points = animalCount - 4
                score += points
                breakdown.append("Animals (\(animalCount) cards: \(points) pts)")
            }
            
            let ribbonCount = captured.ribbonCount
            if ribbonCount >= 5 {
                let points = ribbonCount - 4
                score += points
                breakdown.append("Ribbons (\(ribbonCount) cards: \(points) pts)")
            }
            
            if captured.hasRedRibbonSet {
                score += 3
                breakdown.append("Red Ribbons (3 pts)")
            }
            if captured.hasBlueRibbonSet {
                score += 3
                breakdown.append("Blue Ribbons (3 pts)")
            }
             if captured.hasGreenRibbonSet {
                 score += 3
                 breakdown.append("Green Ribbons (3 pts)")
            }
            
            let junkValue = captured.junkCount
            if junkValue >= 10 {
                let points = junkValue - 9
                score += points
                breakdown.append("Junk (\(junkValue) value: \(points) pts)")
            }
            
            gameState.players[i].score = score
            gameState.players[i].scoreBreakdown = breakdown
        }
    }
}
