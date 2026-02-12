//
//  ContentView.swift
//  GoStop
//
//  Created on 2026-02-08.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var gameState = GameState()
    @StateObject private var gameEngine: GameEngine
    @Namespace private var animation
    @State private var testBridge: TestBridge?
    @State private var showReplayList = false
    @State private var showHelp = false
    
    init() {
        let state = GameState()
        _gameState = StateObject(wrappedValue: state)
        _gameEngine = StateObject(wrappedValue: GameEngine(gameState: state))
    }
    
    private struct MainLayout {
        let topOpponent: CGFloat
        let table: CGFloat
        let bottomOpponent: CGFloat
        let message: CGFloat
        let playerHand: CGFloat
    }
    
    private func clamped(_ value: CGFloat, lower: CGFloat, upper: CGFloat) -> CGFloat {
        min(upper, max(lower, value))
    }
    
    private func reduce(_ value: inout CGFloat, min minValue: CGFloat, deficit: inout CGFloat) {
        guard deficit > 0 else { return }
        let reducible = max(0, value - minValue)
        let delta = min(reducible, deficit)
        value -= delta
        deficit -= delta
    }
    
    private func expand(_ value: inout CGFloat, max maxValue: CGFloat, surplus: inout CGFloat) {
        guard surplus > 0 else { return }
        let expandable = max(0, maxValue - value)
        let delta = min(expandable, surplus)
        value += delta
        surplus -= delta
    }
    
    private func makeMainLayout(totalHeight: CGFloat) -> MainLayout {
        let baseHeight = max(240, totalHeight)
        
        var topOpponent = clamped(baseHeight * 0.11, lower: 54, upper: 94)
        var bottomOpponent = clamped(baseHeight * 0.11, lower: 54, upper: 94)
        var table = clamped(baseHeight * 0.42, lower: 170, upper: 430)
        var message = clamped(baseHeight * 0.065, lower: 34, upper: 50)
        var playerHand = clamped(baseHeight * 0.235, lower: 96, upper: 180)
        
        var total = topOpponent + table + bottomOpponent + message + playerHand
        
        if total > baseHeight {
            var deficit = total - baseHeight
            // Keep table readability as high priority: reduce opponent/message first.
            reduce(&topOpponent, min: 46, deficit: &deficit)
            reduce(&bottomOpponent, min: 46, deficit: &deficit)
            reduce(&message, min: 30, deficit: &deficit)
            reduce(&playerHand, min: 90, deficit: &deficit)
            reduce(&table, min: 150, deficit: &deficit)
        } else if total < baseHeight {
            var surplus = baseHeight - total
            // Expand table first to maximize card visibility.
            expand(&table, max: 460, surplus: &surplus)
            expand(&playerHand, max: 190, surplus: &surplus)
            expand(&topOpponent, max: 102, surplus: &surplus)
            expand(&bottomOpponent, max: 102, surplus: &surplus)
        }
        
        total = topOpponent + table + bottomOpponent + message + playerHand
        if total > baseHeight {
            var overflow = total - baseHeight
            reduce(&table, min: 120, deficit: &overflow)
            reduce(&playerHand, min: 80, deficit: &overflow)
            reduce(&message, min: 26, deficit: &overflow)
            reduce(&topOpponent, min: 40, deficit: &overflow)
            reduce(&bottomOpponent, min: 40, deficit: &overflow)
        }
        
        total = topOpponent + table + bottomOpponent + message + playerHand
        if total > baseHeight {
            let scale = baseHeight / total
            topOpponent *= scale
            table *= scale
            bottomOpponent *= scale
            message *= scale
            playerHand *= scale
        }
        
        return MainLayout(
            topOpponent: topOpponent,
            table: table,
            bottomOpponent: bottomOpponent,
            message: message,
            playerHand: playerHand
        )
    }
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.1, green: 0.3, blue: 0.2),
                    Color(red: 0.2, green: 0.4, blue: 0.3)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            GeometryReader { proxy in
                let safeAreaHeight = proxy.size.height - proxy.safeAreaInsets.top - proxy.safeAreaInsets.bottom
                let mainLayout = makeMainLayout(totalHeight: safeAreaHeight)
                let compactLayout = safeAreaHeight < 680
                
                VStack(spacing: 0) {
                    // Top opponent
                    OpponentView(
                        player: gameState.players[1],
                        isCurrent: gameState.currentPlayerIndex == 1,
                        compactMode: compactLayout || mainLayout.topOpponent < 86
                    )
                        .frame(height: mainLayout.topOpponent)
                        .clipped()
                    
                    // Table area
                    TableView(
                        cards: gameState.tableCards,
                        drawPileCount: gameState.drawPile.count,
                        selectedHandCard: gameState.selectedHandCard,
                        pendingMatchCard: gameState.pendingMatchCard,
                        turnStep: gameState.turnStep,
                        namespace: animation,
                        tableCenterId: gameState.tableCenterId,
                        drawPileId: gameState.drawPileId,
                        onCardTap: { card in
                            gameEngine.selectTableCardForMatch(card)
                        }
                    )
                    .frame(height: mainLayout.table)
                    .clipped()
                    
                    // Bottom opponent
                    OpponentView(
                        player: gameState.players[2],
                        isCurrent: gameState.currentPlayerIndex == 2,
                        compactMode: compactLayout || mainLayout.bottomOpponent < 86
                    )
                        .frame(height: mainLayout.bottomOpponent)
                        .clipped()
                    
                    // Message bar
                    Text(gameState.message)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity, minHeight: mainLayout.message, maxHeight: mainLayout.message)
                        .background(Color.black.opacity(0.3))
                    
                    // Player hand
                    PlayerHandView(
                        player: gameState.players[0],
                        isCurrent: gameState.currentPlayerIndex == 0,
                        namespace: animation,
                        compactMode: compactLayout || mainLayout.playerHand < 136,
                        onCardTap: { card in
                            gameEngine.playHandCard(card)
                        }
                    )
                    .frame(height: mainLayout.playerHand)
                    .clipped()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.vertical, 4)
            }
            
            // Flying Card Animation (Intermediate State)
            if let flyingCard = gameEngine.animatingPlayedCard {
                CardView(
                    card: flyingCard,
                    namespace: animation,
                    matchedGeometryId: gameEngine.animationTargetID ?? flyingCard.id,
                    isSource: false
                )
                .frame(width: 60, height: 90)
                .zIndex(50) // Above table, below effects
                .transition(.identity)
            }
            
            // Effect Overlay
            if let effect = gameState.matchEffect {
                MatchEffectView(effect: effect)
                    .transition(.scale.combined(with: .opacity))
                    .zIndex(100)
            }
            
            // Go/Stop Decision Overlay
            if gameState.turnStep == .decision && !gameState.currentPlayer.isAI {
                GoStopDecisionView(
                    currentScore: gameState.currentPlayer.score,
                    onGo: {
                        gameEngine.declareGo()
                    },
                    onStop: {
                        gameEngine.declareStop()
                    }
                )
                .zIndex(200)
                .transition(.scale)
            }
            
            let showInGameButtons = (gameState.gamePhase == .playing || gameState.gamePhase == .dealing || gameState.gamePhase == .scoring)
                && gameState.gamePhase != .setup
                && gameState.gamePhase != .gameOver
                && !gameState.isReplayMode
                && !showReplayList
            
            if showInGameButtons {
                VStack {
                    HStack(spacing: 10) {
                        Spacer()
                        
                        Button(action: { showHelp = true }) {
                            Label("Help", systemImage: "questionmark.circle.fill")
                                .font(.system(size: 14, weight: .bold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(Color.blue.opacity(0.92))
                                .foregroundColor(.white)
                                .clipShape(Capsule())
                        }
                        
                        Button(action: { gameEngine.togglePause() }) {
                            Label(gameState.isPaused ? "Resume" : "Pause", systemImage: gameState.isPaused ? "play.fill" : "pause.fill")
                                .font(.system(size: 14, weight: .bold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(Color.black.opacity(0.7))
                                .foregroundColor(.white)
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 6)
                    
                    Spacer()
                }
                .zIndex(230)
            }
            
            // Start screen overlay
            if gameState.gamePhase == .setup {
                StartScreenView(onStart: {
                    gameEngine.startNewGame()
                }, onReplay: {
                    showReplayList = true
                }, onHelp: {
                    showHelp = true
                })
            }
            
            // Game over overlay
            if gameState.gamePhase == .gameOver {
                GameOverView(
                    players: gameState.players,
                    onRestart: {
                        gameEngine.startNewGame()
                    },
                    onReplay: {
                        showReplayList = true
                    }
                )
            }
            
            // Replay Controls Overlay
            if gameState.isReplayMode {
                VStack {
                    Spacer()
                    HStack(spacing: 30) {
                        Button(action: { gameEngine.stepBackward() }) {
                            Image(systemName: "backward.fill")
                                .font(.title)
                        }
                        
                        Text("Step \(gameState.currentReplayIndex + 1) / \(gameState.currentReplayMoments.count)")
                            .font(.headline)
                        
                        Button(action: { gameEngine.stepForward() }) {
                            Image(systemName: "forward.fill")
                                .font(.title)
                        }
                        
                        Button(action: { gameEngine.exitReplay() }) {
                            Text("Exit Replay")
                                .fontWeight(.bold)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color.red)
                                .cornerRadius(8)
                        }
                    }
                    .padding()
                    .background(Color.black.opacity(0.7))
                    .foregroundColor(.white)
                    .cornerRadius(15)
                    .padding(.bottom, 20)
                }
                .transition(.move(edge: .bottom))
                .zIndex(300)
            }
            
            // Replay List Overlay
            if showReplayList {
                ReplayListView(
                    onSelect: { session in
                        gameEngine.loadReplay(session: session)
                        showReplayList = false
                    },
                    onClose: {
                        showReplayList = false
                    }
                )
                .zIndex(400)
            }
            
            if gameState.isPaused {
                PauseMenuView(
                    onResume: {
                        gameEngine.resumeGame()
                    },
                    onShowHelp: {
                        showHelp = true
                    },
                    onQuitToMenu: {
                        gameEngine.quitToMenu()
                    }
                )
                .transition(.opacity)
                .zIndex(350)
            }
        }
        // Keyboard Support for Replay
        .background(
            Button("") {
                if gameState.isReplayMode {
                    gameEngine.stepForward()
                }
            }
            .keyboardShortcut(.space, modifiers: [])
            .opacity(0)
        )
        .onAppear {
            if testBridge == nil {
                do {
                    testBridge = try TestBridge(gameState: gameState, gameEngine: gameEngine)
                    testBridge?.start()
                } catch {
                    print("Could not start TestBridge: \(error)")
                }
            }
        }
        .onDisappear {
            testBridge?.stop()
        }
        .sheet(isPresented: $showHelp) {
            HelpView()
        }
    }
}


// MARK: - Opponent View
struct OpponentView: View {
    let player: Player
    let isCurrent: Bool
    var compactMode: Bool = false
    
    var body: some View {
        VStack(spacing: compactMode ? 4 : 8) {
            HStack {
                Text(player.name)
                    .font(.system(size: compactMode ? 14 : 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Spacer()
                
                // Visual Hand (Card Backs)
                HStack(spacing: compactMode ? -14 : -22) {
                    ForEach(0..<player.handCards.count, id: \.self) { _ in
                        CardBackView(
                            width: compactMode ? 22 : 30,
                            height: compactMode ? 33 : 45
                        )
                    }
                }
                .animation(.spring(response: 0.38, dampingFraction: 0.82), value: player.handCards.count)
                
                Text("\(player.score) pts")
                    .font(.system(size: compactMode ? 13 : 16, weight: .bold))
                    .foregroundColor(.yellow)
                    .padding(.leading, 8)
            }
            .padding(.horizontal, compactMode ? 10 : 16)
            
            if compactMode {
                Text("광 \(player.capturedCards.brightCount) · 열 \(player.capturedCards.animalCount) · 띠 \(player.capturedCards.ribbonCount) · 피 \(player.capturedCards.junkCount)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.9))
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                // Captured cards scroll view
                CapturedCardsView(captured: player.capturedCards)
                    .padding(.horizontal)
            }
        }
        .padding(.vertical, compactMode ? 4 : 8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isCurrent ? Color.yellow.opacity(0.2) : Color.white.opacity(0.1))
        )
        .padding(.horizontal)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isCurrent ? Color.yellow : Color.clear, lineWidth: 2)
                .padding(.horizontal)
        )
    }
}

// MARK: - Table View
struct TableView: View {
    let cards: [HwatuCard]
    let drawPileCount: Int 
    let selectedHandCard: HwatuCard?
    let pendingMatchCard: HwatuCard?
    let turnStep: TurnStep
    let namespace: Namespace.ID
    let tableCenterId: UUID
    let drawPileId: UUID 
    let onCardTap: (HwatuCard) -> Void
    
    private let cardAspectRatio: CGFloat = 1.5
    private let overlapXRatio: CGFloat = 0.23
    private let overlapYRatio: CGFloat = 0.14
    private let gridSpacing: CGFloat = 8
    private let edgePadding: CGFloat = 8
    private let verticalPadding: CGFloat = 6
    private let headerHeight: CGFloat = 56
    private let minCardWidth: CGFloat = 20
    private let maxCardWidth: CGFloat = 60
    
    private struct TableLayout {
        let columns: Int
        let cardWidth: CGFloat
        let spacing: CGFloat
        let cardAspectRatio: CGFloat
        let overlapXRatio: CGFloat
        let overlapYRatio: CGFloat
        
        var cardHeight: CGFloat {
            cardWidth * cardAspectRatio
        }
        
        func stackWidth(for count: Int) -> CGFloat {
            cardWidth + CGFloat(max(0, count - 1)) * cardWidth * overlapXRatio
        }
        
        func stackHeight(for count: Int) -> CGFloat {
            cardHeight + CGFloat(max(0, count - 1)) * cardHeight * overlapYRatio
        }
        
        func xOffset(for index: Int) -> CGFloat {
            CGFloat(index) * cardWidth * overlapXRatio
        }
        
        func yOffset(for index: Int) -> CGFloat {
            CGFloat(index) * cardHeight * overlapYRatio
        }
    }
    
    // Group cards by month to prevent overflow
    var groupedCards: [(Int, [HwatuCard])] {
        let grouped = Dictionary(grouping: cards) { $0.month.rawValue }
        return grouped.sorted { $0.key < $1.key }
    }
    
    private var maxStackCount: Int {
        max(1, groupedCards.map { $0.1.count }.max() ?? 1)
    }
    
    private func layout(for size: CGSize) -> TableLayout {
        let groupCount = max(groupedCards.count, 1)
        let minimumColumns = min(3, groupCount)
        let maximumColumns = min(8, groupCount)
        
        let usableWidth = max(120, size.width - (edgePadding * 2))
        let usableHeight = max(60, size.height - headerHeight - (verticalPadding * 2))
        
        let stackWidthFactor = 1 + CGFloat(maxStackCount - 1) * overlapXRatio
        let stackHeightFactor = cardAspectRatio * (1 + CGFloat(maxStackCount - 1) * overlapYRatio)
        
        var bestColumns = minimumColumns
        var bestCardWidth: CGFloat = 0
        
        for columns in minimumColumns...maximumColumns {
            let rows = Int(ceil(Double(groupCount) / Double(columns)))
            let totalHorizontalSpacing = CGFloat(columns - 1) * gridSpacing
            let totalVerticalSpacing = CGFloat(max(0, rows - 1)) * gridSpacing
            
            let cellWidth = (usableWidth - totalHorizontalSpacing) / CGFloat(columns)
            let cellHeight = (usableHeight - totalVerticalSpacing) / CGFloat(rows)
            
            guard cellWidth > 0, cellHeight > 0 else { continue }
            
            let widthLimitedCard = cellWidth / stackWidthFactor
            let heightLimitedCard = cellHeight / stackHeightFactor
            let candidateCardWidth = min(maxCardWidth, widthLimitedCard, heightLimitedCard)
            
            if candidateCardWidth > bestCardWidth {
                bestCardWidth = candidateCardWidth
                bestColumns = columns
            }
        }
        
        return TableLayout(
            columns: bestColumns,
            cardWidth: max(minCardWidth, bestCardWidth),
            spacing: gridSpacing,
            cardAspectRatio: cardAspectRatio,
            overlapXRatio: overlapXRatio,
            overlapYRatio: overlapYRatio
        )
    }
    
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                HStack {
                    Text("Table")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    // Draw Pile (Dummy Stack)
                    if drawPileCount > 0 {
                        ZStack {
                            ForEach(0..<min(drawPileCount, 5), id: \.self) { index in
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color.red)
                                    .frame(width: 40, height: 60)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(Color.white.opacity(0.3), lineWidth: 1)
                                    )
                                    .shadow(radius: 2)
                                    .offset(x: CGFloat(index) * 1, y: CGFloat(index) * -1)
                            }
                            
                            // Top card anchor for animation
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.clear)
                                .frame(width: 40, height: 60)
                                .matchedGeometryEffect(id: drawPileId, in: namespace, isSource: true)
                        }
                        .padding(.trailing)
                    }
                }
                .padding(.horizontal)
                
                // Grouped Grid for Space Efficiency (No Scroll)
                GeometryReader { proxy in
                    let tableLayout = layout(for: proxy.size)
                    let columns = Array(
                        repeating: GridItem(.flexible(), spacing: tableLayout.spacing, alignment: .top),
                        count: tableLayout.columns
                    )
                    
                    LazyVGrid(columns: columns, spacing: tableLayout.spacing) {
                        ForEach(groupedCards, id: \.0) { (_, monthCards) in
                            let stackWidth = tableLayout.stackWidth(for: monthCards.count)
                            let stackHeight = tableLayout.stackHeight(for: monthCards.count)
                            
                            ZStack(alignment: .topLeading) {
                                ForEach(Array(monthCards.enumerated()), id: \.element.id) { index, card in
                                    let isMatching = (selectedHandCard != nil && card.month == selectedHandCard?.month) ||
                                                     (pendingMatchCard != nil && card.month == pendingMatchCard?.month)
                                    let stackDepth = monthCards.count
                                    let centeredIndex = Double(index) - (Double(stackDepth - 1) / 2.0)
                                    let fanRotation = centeredIndex * 1.4
                                    let topCardShrink = CGFloat(index) * 0.012
                                    
                                    CardView(
                                        card: card,
                                        isHighlighted: isMatching,
                                        namespace: namespace,
                                        matchedGeometryId: card.id,
                                        width: tableLayout.cardWidth,
                                        height: tableLayout.cardHeight
                                    )
                                        .rotationEffect(.degrees(fanRotation), anchor: .topLeading)
                                        .scaleEffect(max(0.95, 1 - topCardShrink), anchor: .topLeading)
                                        .offset(x: tableLayout.xOffset(for: index), y: tableLayout.yOffset(for: index))
                                        .zIndex(Double(index))
                                        .onTapGesture {
                                            if turnStep == .matchHandCard && isMatching {
                                                onCardTap(card)
                                            }
                                        }
                                }
                            }
                            .frame(width: stackWidth, height: stackHeight, alignment: .topLeading)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                            .overlay(alignment: .topTrailing) {
                                if monthCards.count > 1 {
                                    Text("x\(monthCards.count)")
                                        .font(.system(size: max(10, tableLayout.cardWidth * 0.22), weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.black.opacity(0.65))
                                        .clipShape(Capsule())
                                        .padding(2)
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .padding(.horizontal, edgePadding)
                    .padding(.vertical, verticalPadding)
                    .animation(.spring(response: 0.45, dampingFraction: 0.84), value: cards.map(\.id))
                }
            }
            // Center Target for Animation
            Color.clear
                .frame(width: 60, height: 90)
                .matchedGeometryEffect(id: tableCenterId, in: namespace, isSource: true)
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.brown.opacity(0.3))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.yellow.opacity(0.5), lineWidth: 2)
                )
        )
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }
}

// MARK: - Player Hand View
struct PlayerHandView: View {
    let player: Player
    let isCurrent: Bool
    let namespace: Namespace.ID
    var compactMode: Bool = false
    let onCardTap: (HwatuCard) -> Void
    
    @State private var showScoreDetails = false
    
    var body: some View {
        VStack(spacing: compactMode ? 4 : 8) {
            HStack {
                Text(player.name)
                    .font(.system(size: compactMode ? 15 : 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Spacer()
                
                // Score Display with Tooltip
                Button(action: { showScoreDetails.toggle() }) {
                    HStack(spacing: 4) {
                        Text("\(player.score) pts")
                            .font(.system(size: compactMode ? 13 : 16, weight: .bold))
                            .foregroundColor(.yellow)
                        
                        Image(systemName: "questionmark.circle.fill")
                            .font(.system(size: compactMode ? 12 : 14))
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .padding(.horizontal, compactMode ? 6 : 8)
                    .padding(.vertical, compactMode ? 3 : 4)
                    .background(Color.black.opacity(0.3))
                    .cornerRadius(12)
                }
                .popover(isPresented: $showScoreDetails) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Score Breakdown")
                            .font(.headline)
                            .padding(.bottom, 4)
                        
                        if player.scoreBreakdown.isEmpty {
                             Text("No points yet.")
                                .foregroundColor(.secondary)
                        } else {
                            ForEach(player.scoreBreakdown, id: \.self) { detail in
                                Text("• \(detail)")
                            }
                        }
                    }
                    .padding()
                    .popoverCompactAdaptationIfAvailable()
                }
                
                if compactMode {
                    Text("광 \(player.capturedCards.brightCount) · 열 \(player.capturedCards.animalCount) · 띠 \(player.capturedCards.ribbonCount) · 피 \(player.capturedCards.junkCount)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))
                        .lineLimit(1)
                } else {
                    // Captured Cards
                    CapturedCardsView(captured: player.capturedCards)
                        .frame(maxWidth: 300)
                }
            }
            .padding(.horizontal, compactMode ? 10 : 16)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: compactMode ? -8 : -10) { // Overlap hand cards slightly better
                    ForEach(player.handCards) { card in
                        CardView(card: card, namespace: namespace, matchedGeometryId: card.id)
                            .onTapGesture {
                                if isCurrent {
                                    onCardTap(card)
                                }
                        }
                    }
                }
                .animation(.spring(response: 0.42, dampingFraction: 0.82), value: player.handCards.map(\.id))
                .padding(.horizontal, compactMode ? 10 : 16)
                .padding(.vertical, compactMode ? 6 : 10)
            }
        }
        .padding(.vertical, compactMode ? 4 : 8)
        .background(Color.white.opacity(0.1))
    }
}

// MARK: - Card View
struct CardView: View {
    let card: HwatuCard
    var isHighlighted: Bool = false
    var namespace: Namespace.ID?
    var matchedGeometryId: UUID?
    var isSource: Bool = true // Added property
    var width: CGFloat = 60
    var height: CGFloat = 90
    
    var body: some View {
        let cornerRadius = max(3, width * 0.07)
        let normalLineWidth = max(1, width * 0.02)
        let highlightLineWidth = max(1.5, width * 0.05)
        let highlightScale = width < 36 ? 1.08 : 1.15
        
        ZStack {
            // Background Image (Real PNG Asset)
            if card.month.rawValue >= 1 && card.month.rawValue <= 12 && card.imageIndex >= 1 && card.imageIndex <= 4 {
               Image("Month\(card.month.rawValue)_\(card.imageIndex)")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .background(Color.white)
            } else {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color.white)
                    .overlay(Text("?"))
            }
            
            // Selection Highlight (Yellow Border/Glow)
            if isHighlighted {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.yellow, lineWidth: highlightLineWidth)
                    .shadow(color: .yellow, radius: 5, x: 0, y: 0)
            } else {
                 RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.black.opacity(0.1), lineWidth: normalLineWidth)
            }
        }
        .frame(width: width, height: height)
        .cornerRadius(cornerRadius)
        .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
        // Animation Modifiers
        .scaleEffect(isHighlighted ? highlightScale : 1.0) // Pop effect when highlighted
        .animation(.spring(response: 0.4, dampingFraction: 0.5), value: isHighlighted)
        // Geometry Matching
        .if(namespace != nil && matchedGeometryId != nil) { view in
            view.matchedGeometryEffect(id: matchedGeometryId!, in: namespace!, isSource: isSource)
        }
    }
}

extension View {
    @ViewBuilder func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }

    @ViewBuilder
    func popoverCompactAdaptationIfAvailable() -> some View {
        if #available(iOS 16.4, *) {
            self.presentationCompactAdaptation(.popover)
        } else {
            self
        }
    }
}

// MARK: - Captured Card Count
struct CapturedCardCount: View {
    let emoji: String
    let count: Int
    
    var body: some View {
        HStack(spacing: 4) {
            Text(emoji)
                .font(.system(size: 16))
            Text("\(count)")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.black.opacity(0.3))
        )
    }
}

// MARK: - Start Screen
struct StartScreenView: View {
    let onStart: () -> Void
    let onReplay: () -> Void
    let onHelp: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.8)
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Text("🎴")
                    .font(.system(size: 80))
                
                Text("Go-Stop")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Korean Hwatu Card Game")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.white.opacity(0.8))
                
                VStack(spacing: 16) {
                    Button(action: onStart) {
                        Text("Start Game")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 40)
                            .padding(.vertical, 16)
                            .background(
                                LinearGradient(
                                    gradient: Gradient(colors: [Color.green, Color.blue]),
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(16)
                            .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
                    }
                    
                    Button(action: onReplay) {
                        Text("View Replays")
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 30)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.2))
                            .cornerRadius(12)
                    }
                    
                    Button(action: onHelp) {
                        Text("How To Play")
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 30)
                            .padding(.vertical, 12)
                            .background(Color.blue.opacity(0.75))
                            .cornerRadius(12)
                    }
                }
            }
        }
    }
}

#Preview {
    ContentView()
}

// MARK: - Match Effect View
struct MatchEffectView: View {
    let effect: MatchEffect
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 1.0
    
    var body: some View {
        ZStack {
            // Flash background
            Color.white.opacity(0.3)
                .ignoresSafeArea()
                .onAppear {
                    withAnimation(.easeOut(duration: 0.3)) {
                        opacity = 0.0
                    }
                }
            
            // Impact Text and Shape
            ZStack {
                Circle()
                    .fill(Color.red)
                    .frame(width: 150, height: 150)
                    .shadow(color: .black.opacity(0.5), radius: 10, x: 0, y: 5)
                
                Text(textForEffect(effect.type))
                    .font(.system(size: 80, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }
            .scaleEffect(scale)
            .opacity(opacity)
            .onAppear {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.4)) {
                    scale = 1.2
                }
                
                // Fade out
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    withAnimation {
                        opacity = 0.0
                    }
                }
            }
        }
    }
    
    func textForEffect(_ type: MatchEffect.MatchType) -> String {
        switch type {
        case .match: return "짝!"
        case .boom: return "쪽!"
        case .dadak: return "따닥!"
        }
    }
}

// MARK: - Go/Stop Decision View
struct GoStopDecisionView: View {
    let currentScore: Int
    let onGo: () -> Void
    let onStop: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.6)
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Text("Current Score: \(currentScore)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Go or Stop?")
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundColor(.yellow)
                    .shadow(color: .orange, radius: 2, x: 0, y: 2)
                
                HStack(spacing: 40) {
                    Button(action: onGo) {
                        Text("GO")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(width: 120, height: 80)
                            .background(Color.blue)
                            .cornerRadius(20)
                            .shadow(color: .blue.opacity(0.5), radius: 10, x: 0, y: 5)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color.white.opacity(0.5), lineWidth: 2)
                            )
                    }
                    
                    Button(action: onStop) {
                        Text("STOP")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(width: 120, height: 80)
                            .background(Color.red)
                            .cornerRadius(20)
                            .shadow(color: .red.opacity(0.5), radius: 10, x: 0, y: 5)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color.white.opacity(0.5), lineWidth: 2)
                            )
                    }
                }
            }
            .padding(40)
            .background(
                RoundedRectangle(cornerRadius: 30)
                    .fill(Color(white: 0.2))
                    .shadow(radius: 20)
            )
        }
    }
}

// MARK: - New Visual Components

struct CardBackView: View {
    var width: CGFloat = 30
    var height: CGFloat = 45
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.red)
                .frame(width: width, height: height)
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.white.opacity(0.3), lineWidth: 1)
                )
            
            Circle()
                .fill(Color.black.opacity(0.2))
                .frame(width: width * 0.6, height: width * 0.6)
        }
        .shadow(radius: 1)
    }
}

struct CapturedCardsView: View {
    let captured: CapturedCards
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 15) { // Spacing between groups
                // Brights
                if !captured.brights.isEmpty {
                    cardGroup(captured.brights)
                }
                
                // Animals
                if !captured.animals.isEmpty {
                    cardGroup(captured.animals)
                }
                
                // Ribbons
                if !captured.ribbons.isEmpty {
                    cardGroup(captured.ribbons)
                }
                
                // Junks
                if !captured.junks.isEmpty {
                    cardGroup(captured.junks)
                }
            }
            .padding(.horizontal, 8)
        }
        .frame(height: 50)
        .background(Color.black.opacity(0.3))
        .cornerRadius(8)
    }
    
    @ViewBuilder
    func cardGroup(_ cards: [HwatuCard]) -> some View {
        HStack(spacing: -20) {
            ForEach(cards) { card in
                // Small card preview
                ZStack {
                     if card.month.rawValue >= 1 && card.month.rawValue <= 12 && card.imageIndex >= 1 && card.imageIndex <= 4 {
                        Image("Month\(card.month.rawValue)_\(card.imageIndex)")
                             .resizable()
                             .aspectRatio(contentMode: .fit)
                             .background(Color.white)
                     } else {
                         RoundedRectangle(cornerRadius: 3)
                             .fill(Color.white)
                     }
                }
                .frame(width: 30, height: 45)
                .cornerRadius(3)
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .stroke(Color.black.opacity(0.2), lineWidth: 0.5)
                )
            }
        }
    }
}

// MARK: - Replay List View
struct ReplayListView: View {
    let onSelect: (ReplaySession) -> Void
    let onClose: () -> Void
    
    @State private var replays: [ReplaySessionMetadata] = []
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)
            
            VStack(spacing: 20) {
                HStack {
                    Text("Select Replay")
                        .font(.title2.bold())
                        .foregroundColor(.white)
                    Spacer()
                    Button(action: onClose) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title)
                            .foregroundColor(.gray)
                    }
                }
                .padding(.horizontal)
                
                if replays.isEmpty {
                    Text("No replays found.")
                        .foregroundColor(.secondary)
                        .padding()
                } else {
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(replays) { meta in
                                Button(action: {
                                    if let session = ReplayManager.shared.load(fileName: meta.fileName) {
                                        onSelect(session)
                                    }
                                }) {
                                    HStack {
                                        VStack(alignment: .leading) {
                                            Text(meta.fileName)
                                                .fontWeight(.medium)
                                                .foregroundColor(.white)
                                            Text(meta.date, style: .date)
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                            Text(meta.date, style: .time)
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                        Spacer()
                                        Image(systemName: "play.circle.fill")
                                            .font(.title2)
                                            .foregroundColor(.accentColor)
                                    }
                                    .padding()
                                    .background(Color.white.opacity(0.05))
                                    .cornerRadius(10)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .padding(.vertical)
            .frame(maxWidth: 400, maxHeight: 600)
            .background(Color(white: 0.1).cornerRadius(20))
            .shadow(radius: 20)
            .padding()
        }
        .onAppear {
            replays = ReplayManager.shared.listReplays()
        }
    }
}

// MARK: - Game Over View
struct GameOverView: View {
    let players: [Player]
    let onRestart: () -> Void
    let onReplay: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.9)
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Text("🎴")
                    .font(.system(size: 80))
                
                Text("Game Over!")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                // Show scores
                VStack(spacing: 16) {
                    ForEach(players.sorted(by: { $0.score > $1.score })) { player in
                        HStack {
                            Text(player.name)
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundColor(.white)
                            
                            Spacer()
                            
                            Text("\(player.score) pts")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(player.score == players.map { $0.score }.max() ? .yellow : .white)
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.white.opacity(0.1))
                        )
                    }
                }
                .padding(.horizontal, 40)
                
                VStack(spacing: 16) {
                    Button(action: onRestart) {
                        Text("Play Again")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 40)
                            .padding(.vertical, 16)
                            .background(
                                LinearGradient(
                                    gradient: Gradient(colors: [Color.green, Color.blue]),
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(16)
                            .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
                    }
                    
                    Button(action: onReplay) {
                        Text("View Replays")
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 30)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.15))
                            .cornerRadius(12)
                    }
                }
            }
        }
    }
}
