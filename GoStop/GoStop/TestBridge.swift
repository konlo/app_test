import Foundation
import Network

class TestBridge {
    private let apiEngine: APIEngine
    private let listener: NWListener
    private let queue = DispatchQueue(label: "com.gostop.testbridge")
    private var receiveBuffers: [ObjectIdentifier: Data] = [:]
    
    init(gameState: GameState, gameEngine: GameEngine, port: UInt16 = 8080) throws {
        self.apiEngine = APIEngine(gameState: gameState, gameEngine: gameEngine)
        self.listener = try NWListener(using: .tcp, on: NWEndpoint.Port(rawValue: port)!)
        
        self.listener.stateUpdateHandler = { state in
            switch state {
            case .ready:
                print("TestBridge ready on port \(port)")
            case .failed(let error):
                print("TestBridge failed: \(error)")
            default:
                break
            }
        }
        
        self.listener.newConnectionHandler = { [weak self] connection in
            self?.handleConnection(connection)
        }
    }
    
    func start() {
        listener.start(queue: queue)
    }
    
    func stop() {
        listener.cancel()
    }
    
    private func handleConnection(_ connection: NWConnection) {
        receiveBuffers[ObjectIdentifier(connection)] = Data()
        connection.start(queue: queue)
        receive(on: connection)
    }
    
    private func receive(on connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            if let data = data, !data.isEmpty {
                self?.appendReceivedData(data, on: connection)
            }
            
            if isComplete {
                self?.flushPendingData(on: connection)
                self?.receiveBuffers.removeValue(forKey: ObjectIdentifier(connection))
                connection.cancel()
            } else if error == nil {
                self?.receive(on: connection)
            } else {
                self?.receiveBuffers.removeValue(forKey: ObjectIdentifier(connection))
            }
        }
    }
    
    private func appendReceivedData(_ data: Data, on connection: NWConnection) {
        let key = ObjectIdentifier(connection)
        var buffer = receiveBuffers[key] ?? Data()
        buffer.append(data)
        let delimiter = Data([0x0A]) // '\n'
        
        while let range = buffer.range(of: delimiter) {
            let packet = buffer.subdata(in: buffer.startIndex..<range.lowerBound)
            buffer.removeSubrange(buffer.startIndex...range.lowerBound)
            if packet.isEmpty { continue }
            processCommandData(packet, on: connection)
        }
        
        receiveBuffers[key] = buffer
    }
    
    private func flushPendingData(on connection: NWConnection) {
        let key = ObjectIdentifier(connection)
        guard let packet = receiveBuffers[key], !packet.isEmpty else { return }
        processCommandData(packet, on: connection)
    }
    
    private func processCommandData(_ data: Data, on connection: NWConnection) {
        do {
            let decoder = JSONDecoder()
            let command = try decoder.decode(APICommand.self, from: data)
            
            // Execute on main thread because it triggers UI updates
            DispatchQueue.main.async {
                let response = self.apiEngine.handleCommand(command)
                self.sendResponse(response, on: connection)
            }
        } catch {
            let response = APIResponse(status: "error", error: "Invalid JSON: \(error.localizedDescription)")
            sendResponse(response, on: connection)
        }
    }
    
    private func sendResponse(_ response: APIResponse, on connection: NWConnection) {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            var data = try encoder.encode(response)
            data.append(0x0A)
            
            connection.send(content: data, completion: .contentProcessed({ error in
                if let error = error {
                    print("Send error: \(error)")
                }
            }))
        } catch {
            print("Encoding error: \(error)")
        }
    }
}
