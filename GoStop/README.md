# Go-Stop (화투) - Korean Card Game

A traditional Korean Hwatu card game for iOS, designed for international players.

## 🎴 About Go-Stop

Go-Stop (also known as Godori) is one of the most popular card games in Korea, played with Hwatu (화투) cards. This app brings the authentic experience of Go-Stop to your iPhone with:

- **48 Traditional Hwatu Cards** - All 12 months with proper card types
- **3-Player Game** - You vs 2 AI opponents
- **Complete Rules** - Following traditional Korean Go-Stop rules
- **English Interface** - Perfect for learning the game

## 🚀 Current Status

**Version**: 0.1.0 (MVP in Progress)

### ✅ Completed Features

- 48-card Hwatu deck with all proper types (Bright, Animal, Ribbon, Junk)
- Card dealing system (7 cards per player, 6 on table)
- Basic game UI with table and player hands
- Player and game state management
- Captured cards tracking by category

### 🚧 In Progress

- Card matching logic
- Turn-based gameplay
- Basic AI opponent
- Score calculation

### 📋 Planned Features

- Special events (Bomb, Shake, Steal, Clear Table)
- Complete scoring system with bonuses
- Go/Stop mechanism
- Advanced AI strategy
- Animations and effects
- Interactive tutorial
- Actual Hwatu card graphics

## 🎮 How to Play (Basic Rules)

1. **Setup**: 3 players, 7 cards each, 6 cards on table
2. **Turn**: Play a card from hand → Match by month → Draw a card → Match again
3. **Capture**: Matching cards are captured to your collection
4. **Score**: Collect sets of Brights, Animals, Ribbons, and Junks
5. **Win**: Reach 3+ points and declare "Stop" to win the round

## 🏗️ Project Structure

```
GoStop/
├── GoStop/
│   ├── GoStopApp.swift          # App entry point
│   ├── ContentView.swift        # Main game UI
│   ├── Models/
│   │   ├── HwatuCard.swift      # Card definitions (48 cards)
│   │   ├── Player.swift         # Player model
│   │   └── GameState.swift      # Game state manager
│   └── Assets.xcassets/
└── project.yml                  # XcodeGen configuration
```

## 🛠️ Technical Stack

- **Language**: Swift 5.9+
- **Framework**: SwiftUI
- **Platform**: iOS 15.0+
- **Architecture**: MVVM + Game State Pattern

## 📱 Running the Project

1. Open `GoStop.xcodeproj` in Xcode
2. Select a simulator (iPhone 15 recommended)
3. Press ⌘R to build and run

## 🎯 Development Roadmap

### Phase 1: MVP (Current)
- [x] Card system
- [x] Basic UI
- [x] Dealing logic
- [ ] Matching logic
- [ ] Turn system
- [ ] Basic scoring

### Phase 2: Complete Rules
- [ ] Special events
- [ ] Full scoring system
- [ ] Go/Stop mechanism

### Phase 3: Polish
- [ ] Better AI
- [ ] Animations
- [ ] Tutorial
- [ ] Real Hwatu graphics

## 📖 Learn More

- [Full Implementation Plan](../walkthrough.md)
- Traditional Go-Stop rules included in-game

## 📝 License

This project is for educational and entertainment purposes.

---

Made with ❤️ for spreading Korean culture 🇰🇷
