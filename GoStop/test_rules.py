import subprocess
import json
import os
import time
import random

class GoStopAgent:
    def __init__(self, cli_path):
        self.process = subprocess.Popen(
            [cli_path],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            bufsize=1
        )
        # In blocking mode, each readline() will wait for a line
        self.get_response() # Read ready message

    def send_command(self, action, **kwargs):
        command = {"action": action}
        command.update(kwargs)
        self.process.stdin.write(json.dumps(command) + "\n")
        self.process.stdin.flush()
        
    def get_response(self):
        # Blocking read for one line
        line = self.process.stdout.readline()
        if line:
            try:
                return json.loads(line)
            except json.JSONDecodeError:
                print(f"Error decoding JSON: {line}")
                return None
        return None

    def start_game(self):
        self.send_command("start")
        return self.get_response()

    def play_auto_game(self):
        resp = self.start_game()
        if not resp or resp.get("status") != "ok":
            print("Failed to start")
            return None
        
        while True:
            state = resp.get("state")
            if not state or state.get("gamePhase") == "gameOver":
                print("\nGame Over!")
                break
            
            # If it's a decision step (Go/Stop)
            if state.get("turnStep") == "decision":
                action = "stop" if random.random() > 0.5 else "go"
                print(f"Decision: {action}")
                self.send_command(action)
                resp = self.get_response()
                continue

            # If it's a match selection step
            if state.get("turnStep") == "matchHandCard":
                pending = state.get("pendingMatchCard")
                if pending:
                    matches = [c for c in state.get("tableCards", []) if c["month"] == pending["month"]]
                    if matches:
                        print(f"Selecting match for {pending['month']}")
                        self.send_command("select", tableCardId=matches[0]["id"])
                        resp = self.get_response()
                        continue

            # Standard play step
            cp_idx = state.get("currentPlayerIndex")
            player = state.get("players")[cp_idx]
            if player["handCards"]:
                card = random.choice(player["handCards"])
                print(f"P{cp_idx} playing {card['month']} month")
                self.send_command("play", cardId=card["id"])
                resp = self.get_response()
            else:
                print("No hand cards, requesting state...")
                self.send_command("state")
                resp = self.get_response()
        
        return state

    def close(self):
        self.send_command("exit")
        self.process.terminate()

def run_simulations(count=1):
    cli_path = "/Users/najongseong/git_repository/app_test/GoStop/GoStopCLI"
    print(f"Running {count} automated game simulations...")
    
    results = []
    for i in range(count):
        print(f"\n--- Game {i+1} ---")
        agent = GoStopAgent(cli_path)
        final_state = agent.play_auto_game()
        if final_state and final_state.get("gameResult"):
            results.append(final_state["gameResult"])
            print(f"Winner: P{final_state['gameResult']['winnerIndex']} with Score {final_state['gameResult']['finalScore']}")
            print(f"Breakdown: {final_state['gameResult']['breakdown']}")
        agent.close()
    
    print(f"\nCompleted {len(results)} games.")

if __name__ == "__main__":
    run_simulations(1)
