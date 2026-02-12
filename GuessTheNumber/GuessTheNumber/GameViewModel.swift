//
//  GameViewModel.swift
//  GuessTheNumber
//
//  Created on 2026-02-08.
//

import SwiftUI

class GameViewModel: ObservableObject {
    // 게임 상태
    @Published var targetNumber: Int = 0
    @Published var currentGuess: String = ""
    @Published var attempts: Int = 0
    @Published var message: String = "1부터 100 사이의 숫자를 맞춰보세요!"
    @Published var messageColor: Color = .primary
    @Published var gameWon: Bool = false
    @Published var bestScore: Int = 0
    @Published var showCelebration: Bool = false
    
    init() {
        loadBestScore()
        startNewGame()
    }
    
    // 새 게임 시작
    func startNewGame() {
        targetNumber = Int.random(in: 1...100)
        currentGuess = ""
        attempts = 0
        message = "1부터 100 사이의 숫자를 맞춰보세요!"
        messageColor = .primary
        gameWon = false
        showCelebration = false
    }
    
    // 추측 확인
    func checkGuess() {
        guard let guess = Int(currentGuess), guess >= 1, guess <= 100 else {
            message = "1부터 100 사이의 숫자를 입력하세요!"
            messageColor = .red
            return
        }
        
        attempts += 1
        
        if guess < targetNumber {
            message = "더 높은 숫자입니다! 📈"
            messageColor = .blue
        } else if guess > targetNumber {
            message = "더 낮은 숫자입니다! 📉"
            messageColor = .orange
        } else {
            message = "정답입니다! 🎉"
            messageColor = .green
            gameWon = true
            showCelebration = true
            saveBestScore()
        }
        
        currentGuess = ""
    }
    
    // 최고 기록 저장
    private func saveBestScore() {
        if bestScore == 0 || attempts < bestScore {
            bestScore = attempts
            UserDefaults.standard.set(bestScore, forKey: "BestScore")
        }
    }
    
    // 최고 기록 불러오기
    private func loadBestScore() {
        bestScore = UserDefaults.standard.integer(forKey: "BestScore")
    }
}
