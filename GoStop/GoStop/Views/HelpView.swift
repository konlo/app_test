import SwiftUI

struct HelpView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            List {
                Section("Game Flow") {
                    Text("1. A player chooses one hand card and plays it to the table.")
                    Text("2. If the month matches table cards, cards are captured based on match rules.")
                    Text("3. Then one card is drawn from the draw pile and resolved the same way.")
                    Text("4. After scoring updates, next player takes a turn.")
                    Text("5. At 3+ points (higher than last Go score), current player can choose Go or Stop.")
                }
                
                Section("Card Types") {
                    Text("Bright (광): high-value special cards.")
                    Text("Animal (열끗): animal cards including Godori birds.")
                    Text("Ribbon (띠): ribbon cards, includes red/blue/green sets.")
                    Text("Junk (피): normal junk and double junk (counts as 2).")
                }
                
                Section("Base Score Rules") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Brights")
                        Text("• 3 bright: 3 points (2 if rain bright included)")
                        Text("• 4 bright: 4 points")
                        Text("• 5 bright: 15 points")
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Special Sets")
                        Text("• Godori (3 bird animals): +5")
                        Text("• Red ribbon set: +3")
                        Text("• Blue ribbon set: +3")
                        Text("• Green ribbon set: +3")
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Count-Based")
                        Text("• Animal 5+ : animalCount - 4")
                        Text("• Ribbon 5+ : ribbonCount - 4")
                        Text("• Junk value 10+ : junkValue - 9")
                    }
                }
                
                Section("Go / Stop Settlement") {
                    Text("Go bonus:")
                    Text("• 1 Go: +1")
                    Text("• 2 Go: +2")
                    Text("• 3+ Go: multiply by 2^(goCount - 2)")
                    Text("Shake: final score x2")
                }
                
                Section("Bak Multipliers (3-player)") {
                    Text("PiBak: if winner has junk score condition and opponent has weak junk, final score x2 per applicable opponent.")
                    Text("GwangBak: if winner has 3+ bright and opponent has 0 bright, final score x2 per applicable opponent.")
                    Text("Multiple Bak conditions can stack as multipliers.")
                }
                
                Section("Tips") {
                    Text("Use pause menu anytime to stop the game.")
                    Text("During your turn, highlighted table cards are valid match targets.")
                    Text("Use replay to study turn-by-turn decisions after the game.")
                }
            }
            .navigationTitle("Go-Stop Help")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
