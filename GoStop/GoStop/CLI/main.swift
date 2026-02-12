import Foundation

// Models are now shared in APIEngine.swift

// MARK: - CLI Logic
class GoStopCLI {
    let gameState: GameState
    let gameEngine: GameEngine
    let apiEngine: APIEngine
    let encoder: JSONEncoder
    
    init() {
        self.gameState = GameState()
        self.gameEngine = GameEngine(gameState: gameState)
        self.apiEngine = APIEngine(gameState: gameState, gameEngine: gameEngine)
        self.encoder = JSONEncoder()
        self.encoder.outputFormatting = [.sortedKeys]
    }
    
    func printResponse(status: String, message: String? = nil, error: String? = nil) {
        let response = APIResponse(
            status: status,
            message: message ?? gameState.message,
            state: gameState,
            error: error
        )
        if let data = try? encoder.encode(response),
           let json = String(data: data, encoding: .utf8) {
            print(json)
            fflush(stdout)
        }
    }
    
    func run() {
        // Initial state
        printResponse(status: "ready", message: "GoStop CLI Ready. Send JSON commands.")
        
        while let line = readLine(), !line.isEmpty {
            guard let data = line.data(using: .utf8) else { continue }
            
            do {
                let cmd = try JSONDecoder().decode(APICommand.self, from: data)
                if cmd.action == "exit" {
                    printResponse(status: "ok", message: "Goodbye")
                    exit(0)
                }
                let response = apiEngine.handleCommand(cmd)
                if let data = try? encoder.encode(response),
                   let json = String(data: data, encoding: .utf8) {
                    print(json)
                    fflush(stdout)
                }
            } catch {
                printResponse(status: "error", error: "Invalid JSON: \(error.localizedDescription)")
            }
        }
    }
}

#if IS_CLI
// Start the CLI
let cli = GoStopCLI()
cli.run()
#endif
