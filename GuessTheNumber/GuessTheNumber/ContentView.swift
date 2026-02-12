//
//  ContentView.swift
//  GuessTheNumber
//
//  Created on 2026-02-08.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = GameViewModel()
    @FocusState private var isInputFocused: Bool
    
    var body: some View {
        ZStack {
            // 그라데이션 배경
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.1, green: 0.2, blue: 0.45),
                    Color(red: 0.2, green: 0.3, blue: 0.6)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 30) {
                // 타이틀
                VStack(spacing: 10) {
                    Image(systemName: "gamecontroller.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.white)
                    
                    Text("숫자 맞추기")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
                .padding(.top, 40)
                
                // 통계 정보
                HStack(spacing: 40) {
                    StatView(title: "시도", value: "\(viewModel.attempts)")
                    StatView(title: "최고 기록", value: viewModel.bestScore > 0 ? "\(viewModel.bestScore)" : "-")
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.white.opacity(0.2))
                )
                .padding(.horizontal)
                
                Spacer()
                
                // 메시지
                Text(viewModel.message)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundColor(viewModel.messageColor == .primary ? .white : viewModel.messageColor)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .frame(minHeight: 60)
                    .animation(.easeInOut, value: viewModel.message)
                
                // 입력 영역
                if !viewModel.gameWon {
                    VStack(spacing: 20) {
                        TextField("숫자를 입력하세요", text: $viewModel.currentGuess)
                            .keyboardType(.numberPad)
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                            .padding()
                            .background(Color.white)
                            .cornerRadius(15)
                            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                            .padding(.horizontal, 40)
                            .focused($isInputFocused)
                        
                        Button(action: {
                            viewModel.checkGuess()
                        }) {
                            Text("확인")
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(
                                    LinearGradient(
                                        gradient: Gradient(colors: [Color.green, Color.blue]),
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(15)
                                .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
                        }
                        .padding(.horizontal, 40)
                        .scaleEffect(viewModel.currentGuess.isEmpty ? 0.95 : 1.0)
                        .animation(.spring(response: 0.3), value: viewModel.currentGuess)
                    }
                }
                
                Spacer()
                
                // 새 게임 버튼
                Button(action: {
                    withAnimation {
                        viewModel.startNewGame()
                    }
                    isInputFocused = false
                }) {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text("새 게임")
                    }
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 15)
                            .fill(Color.white.opacity(0.3))
                    )
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 40)
            }
            
            // 축하 애니메이션
            if viewModel.showCelebration {
                CelebrationView()
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .onTapGesture {
            isInputFocused = false
        }
    }
}

// 통계 뷰
struct StatView: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(spacing: 5) {
            Text(title)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.8))
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
    }
}

// 축하 애니메이션 뷰
struct CelebrationView: View {
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0
    
    var body: some View {
        VStack {
            Text("🎉")
                .font(.system(size: 100))
                .scaleEffect(scale)
                .opacity(opacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) {
                scale = 1.5
                opacity = 1
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                withAnimation(.easeOut(duration: 0.5)) {
                    scale = 0.5
                    opacity = 0
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
