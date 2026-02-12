import SwiftUI

struct PauseMenuView: View {
    let onResume: () -> Void
    let onShowHelp: () -> Void
    let onQuitToMenu: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
            
            VStack(spacing: 18) {
                Text("Game Paused")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                
                Text("Resume anytime or open the rules page.")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white.opacity(0.85))
                
                VStack(spacing: 10) {
                    Button(action: onResume) {
                        Text("Resume")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.green)
                            .foregroundColor(.white)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .cornerRadius(12)
                    }
                    
                    Button(action: onShowHelp) {
                        Text("Rules & Scoring Help")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .cornerRadius(12)
                    }
                    
                    Button(action: onQuitToMenu) {
                        Text("Quit To Menu")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.red)
                            .foregroundColor(.white)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .cornerRadius(12)
                    }
                }
                .padding(.top, 8)
            }
            .padding(22)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(white: 0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.white.opacity(0.2), lineWidth: 1.5)
                    )
            )
            .padding(.horizontal, 24)
        }
    }
}
