import socket
import json
import time
import os
import sys
import select
from datetime import datetime

class GoStopAgent:
    def __init__(self, host='localhost', port=8080):
        self.host = host
        self.port = port
        self.sock = None
        self.last_state = None
        self.last_action = None
        self.last_response = None
        self.stuck_start_time = None
        self.stuck_threshold = 10.0 # seconds
        self.last_action_signature = None
        self.recv_buffer = b""
        self.last_played_month = None
        self.match_select_retry_count = 0
        self.log_file = "game_log.txt"
        self.report_file = "anomaly_report.md"
        self.checklist_file = "rule_checklist_report.md"
        self.play_history = []
        self.max_history = 10
        self.game_count = 0
        self.check_events = []
        self.last_turn_step = None
        self.last_action_step = None
        self.transition_wait_count = 0
        self.recovery_attempts = 0
        self.max_recovery_attempts = 6
        self.checklist_definitions = [
            {
                "id": "state_polling_available",
                "title": "State polling works",
                "description": "Agent can query and parse game state via socket JSON.",
                "required": True
            },
            {
                "id": "game_started",
                "title": "Game can start/resume",
                "description": "From setup/gameOver, a new game can start and move into active phase.",
                "required": True
            },
            {
                "id": "deck_validation_passed",
                "title": "Deck definition validated",
                "description": "Deck has 48 cards and each month has 4 distinct image slots.",
                "required": True
            },
            {
                "id": "invalid_start_rejected",
                "title": "Invalid start rejected",
                "description": "start command is rejected while game is already active.",
                "required": True
            },
            {
                "id": "invalid_go_rejected",
                "title": "Invalid go rejected",
                "description": "go command is rejected when not in valid decision state.",
                "required": True
            },
            {
                "id": "engine_logs_available",
                "title": "Engine logs available",
                "description": "logs command returns internal game debug entries.",
                "required": True
            },
            {
                "id": "agent_turn_detected",
                "title": "Agent turn detected",
                "description": "Agent observes at least one turn where currentPlayerIndex is 0.",
                "required": True
            },
            {
                "id": "select_hand_step_detected",
                "title": "selectHandCard step observed",
                "description": "Turn flow includes selectHandCard for agent.",
                "required": True
            },
            {
                "id": "play_action_success",
                "title": "play action succeeds",
                "description": "Agent can send play(cardId) successfully.",
                "required": True
            },
            {
                "id": "table_selection_handled",
                "title": "table selection handled",
                "description": "When match/select table step appears, select(tableCardId) succeeds.",
                "required": False
            },
            {
                "id": "opponent_turn_detected",
                "title": "Opponent turn detected",
                "description": "At least one opponent turn is observed.",
                "required": True
            },
            {
                "id": "decision_step_detected",
                "title": "Go/Stop decision step observed",
                "description": "decision or decideGoStop step is reached.",
                "required": True
            },
            {
                "id": "stop_action_success",
                "title": "stop action succeeds",
                "description": "Agent can send stop command successfully.",
                "required": True
            },
            {
                "id": "help_action_available",
                "title": "help action available",
                "description": "Agent can fetch game rules/scoring summary via help action.",
                "required": True
            },
            {
                "id": "pause_action_success",
                "title": "pause action succeeds",
                "description": "Agent can pause the game through API command.",
                "required": True
            },
            {
                "id": "paused_state_observed",
                "title": "paused state observed",
                "description": "After pause command, state includes isPaused=true.",
                "required": True
            },
            {
                "id": "resume_action_success",
                "title": "resume action succeeds",
                "description": "Agent can resume the game and clear paused state.",
                "required": True
            },
            {
                "id": "quit_action_success",
                "title": "quit action succeeds",
                "description": "Agent can quit current game to menu/setup state.",
                "required": True
            },
            {
                "id": "quit_state_observed",
                "title": "quit state observed",
                "description": "After quit command, state transitions to setup or gameOver.",
                "required": True
            },
            {
                "id": "game_over_detected",
                "title": "Game over reached",
                "description": "Round ends with gamePhase = gameOver.",
                "required": True
            },
            {
                "id": "runtime_error_free",
                "title": "No runtime anomaly",
                "description": "No stuck state, communication failure, or action fatal error occurred.",
                "required": True
            }
        ]
        self.rule_checks = {}
        
        # Clear old logs/reports
        if os.path.exists(self.log_file): os.remove(self.log_file)
        if os.path.exists(self.report_file): os.remove(self.report_file)
        if os.path.exists(self.checklist_file): os.remove(self.checklist_file)
        self.reset_round_checklist()

    def log(self, message):
        timestamp = datetime.now().strftime("%H:%M:%S")
        msg = f"[{timestamp}] {message}"
        print(msg)
        with open(self.log_file, "a") as f:
            f.write(msg + "\n")

    def add_to_history(self, action, state_summary):
        timestamp = datetime.now().strftime("%H:%M:%S")
        entry = {
            "time": timestamp,
            "action": action,
            "step": state_summary.get("turnStep"),
            "phase": state_summary.get("gamePhase"),
            "msg": state_summary.get("message")
        }
        self.play_history.append(entry)
        if len(self.play_history) > self.max_history:
            self.play_history.pop(0)
    
    def make_action_signature(self, state):
        if not state:
            return None
        players = state.get("players", [])
        hand_count = len(players[0].get("handCards", [])) if players else 0
        return {
            "phase": state.get("gamePhase"),
            "step": state.get("turnStep"),
            "currentPlayerIndex": state.get("currentPlayerIndex"),
            "hand_count": hand_count,
            "table_count": len(state.get("tableCards", [])),
            "draw_count": len(state.get("drawPile", []))
        }

    def reset_round_checklist(self):
        self.rule_checks = {}
        self.check_events = []
        for definition in self.checklist_definitions:
            self.rule_checks[definition["id"]] = {
                "id": definition["id"],
                "title": definition["title"],
                "description": definition["description"],
                "required": definition["required"],
                "status": "PENDING",
                "last_detail": "Not checked yet.",
                "checked_count": 0,
                "events": []
            }

    def mark_check(self, check_id, requested_status, detail):
        if check_id not in self.rule_checks:
            self.log(f"[CHECK][UNKNOWN] {check_id}: {detail}")
            return

        item = self.rule_checks[check_id]
        previous_status = item["status"]
        requested = (requested_status or "PENDING").upper()
        if requested not in {"PASS", "FAIL", "PENDING"}:
            requested = "PENDING"

        if requested == "FAIL":
            stored_status = "FAIL"
        elif requested == "PASS":
            stored_status = "PASS" if previous_status != "FAIL" else "FAIL"
        else:
            stored_status = previous_status

        item["status"] = stored_status
        item["last_detail"] = detail
        item["checked_count"] += 1

        event = {
            "time": datetime.now().strftime("%H:%M:%S"),
            "checkId": check_id,
            "requested": requested,
            "stored": stored_status,
            "detail": detail
        }
        item["events"].append(event)
        self.check_events.append(event)
        self.log(f"[CHECK][{check_id}] requested={requested} stored={stored_status} detail={detail}")

    def get_checklist_summary(self):
        ordered_items = [self.rule_checks[d["id"]] for d in self.checklist_definitions]
        passed = [item for item in ordered_items if item["status"] == "PASS"]
        failed = [item for item in ordered_items if item["status"] == "FAIL"]
        pending = [item for item in ordered_items if item["status"] == "PENDING"]
        required_not_passed = [
            item for item in ordered_items
            if item["required"] and item["status"] != "PASS"
        ]
        return {
            "ordered_items": ordered_items,
            "passed": passed,
            "failed": failed,
            "pending": pending,
            "required_not_passed": required_not_passed,
            "all_required_passed": len(required_not_passed) == 0
        }

    def _escape_md_cell(self, value):
        return str(value).replace("|", "\\|").replace("\n", " ")

    def build_checklist_markdown(self):
        summary = self.get_checklist_summary()
        overall = "PASS" if summary["all_required_passed"] else "FAIL"
        lines = []
        lines.append(f"Overall required checks: {overall}")
        lines.append("")
        lines.append("| Check ID | Required | Status | Description | Last Detail |")
        lines.append("| --- | --- | --- | --- | --- |")
        for item in summary["ordered_items"]:
            lines.append(
                f"| {self._escape_md_cell(item['id'])} | "
                f"{'Yes' if item['required'] else 'No'} | "
                f"{self._escape_md_cell(item['status'])} | "
                f"{self._escape_md_cell(item['description'])} | "
                f"{self._escape_md_cell(item['last_detail'])} |"
            )

        lines.append("")
        lines.append("## Checked (PASS)")
        if summary["passed"]:
            for item in summary["passed"]:
                lines.append(f"- {item['id']}: {item['last_detail']}")
        else:
            lines.append("- None")

        lines.append("")
        lines.append("## Not Satisfied (FAIL/PENDING)")
        not_satisfied = summary["failed"] + summary["pending"]
        if not_satisfied:
            for item in not_satisfied:
                lines.append(f"- [{item['status']}] {item['id']}: {item['last_detail']}")
        else:
            lines.append("- None")

        return "\n".join(lines)

    def generate_checklist_report(self, reason):
        report_lines = []
        report_lines.append("# GoStop Rule Checklist Report")
        report_lines.append(f"Generated at: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
        report_lines.append(f"Round: {self.game_count}")
        report_lines.append(f"Reason: {reason}")
        report_lines.append("")
        report_lines.append(self.build_checklist_markdown())
        report_lines.append("")
        report_lines.append("## Check Event Log")
        report_lines.append("```text")
        if self.check_events:
            for event in self.check_events:
                report_lines.append(
                    f"[{event['time']}] {event['checkId']} "
                    f"requested={event['requested']} stored={event['stored']} detail={event['detail']}"
                )
        else:
            report_lines.append("No check events recorded.")
        report_lines.append("```")
        report_lines.append("")

        with open(self.checklist_file, "a") as f:
            f.write("\n".join(report_lines))
            f.write("\n")
            f.write("=" * 80)
            f.write("\n\n")
        self.log(f"Checklist report updated: {self.checklist_file}")

    def connect(self):
        self.log(f"Connecting to {self.host}:{self.port}...")
        try:
            self.sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            self.sock.connect((self.host, self.port))
            self.recv_buffer = b""
            self.log("Connected Successfully!")
            return True
        except ConnectionRefusedError:
            self.log("Error: Connection refused. Is the GoStop app running in the Simulator?")
            return False
        except OSError as e:
            self.log(f"Error: Failed to connect ({e}).")
            return False

    def send_command(self, action, **kwargs):
        command = {"action": action}
        command.update(kwargs)
        self.last_action = command
        message = (json.dumps(command) + "\n").encode('utf-8')
        try:
            self.sock.sendall(message)
        except Exception as e:
            self.log(f"Failed to send command: {e}")

    def get_response(self, timeout=2.0):
        deadline = time.time() + timeout
        decoder = json.JSONDecoder()
        try:
            while True:
                if self.recv_buffer.strip():
                    try:
                        text = self.recv_buffer.decode("utf-8")
                        stripped = text.lstrip()
                        if not stripped:
                            self.recv_buffer = b""
                            continue
                        leading_ws = len(text) - len(stripped)
                        response, end_index = decoder.raw_decode(stripped)
                        consumed = leading_ws + end_index
                        self.recv_buffer = text[consumed:].encode("utf-8")
                        self.last_response = response
                        if "state" in response:
                            self.last_state = response["state"]
                            # Track history on every state update
                            self.add_to_history(self.last_action.get("action") if self.last_action else "poll", self.last_state)
                        return response
                    except (json.JSONDecodeError, UnicodeDecodeError):
                        pass
                
                remaining = deadline - time.time()
                if remaining <= 0:
                    return None
                
                self.sock.settimeout(remaining)
                data = self.sock.recv(1024 * 1024) # 1MB buffer for large state
                if not data:
                    return None
                self.recv_buffer += data
        except socket.timeout:
            return None
        except Exception as e:
            self.log(f"Error receiving: {e}")
            return None

    def generate_anomaly_report(self, issue, context):
        self.mark_check("runtime_error_free", "FAIL", f"{issue}: {context}")
        self.log(f"!!! ANOMALY DETECTED: {issue}")
        
        history_str = json.dumps(self.play_history, indent=2)
        check_events_str = "\n".join(
            [
                f"[{event['time']}] {event['checkId']} requested={event['requested']} "
                f"stored={event['stored']} detail={event['detail']}"
                for event in self.check_events
            ]
        ) if self.check_events else "No check events recorded."
        
        report = f"""# GoStop AI Anomaly Report
Generated at: {datetime.now().strftime("%Y-%m-%d %H:%M:%S")}
Round: {self.game_count}

## Issue
{issue}

## Context
{context}

## Rule Checklist Snapshot
{self.build_checklist_markdown()}

## Check Event Log
```text
{check_events_str}
```

## Play History (Last {self.max_history} Steps)
```json
{history_str}
```

## Last Action Sent
```json
{json.dumps(self.last_action, indent=2)}
```

## Last Response Received
```json
{json.dumps(self.last_response, indent=2)}
```

## Current Game State (Summary)
```json
{json.dumps(self.last_state, indent=2) if self.last_state else "None"}
```

## Instructions for AI
Please analyze the play history and the game state above. 
1. Look at the sequence of actions leading to the failure.
2. Explain why the game is stuck or why the action failed.
3. Suggest a fix for the game logic or the test agent.
"""
        with open(self.report_file, "w") as f:
            f.write(report)
        self.log(f"Comprehensive anomaly report generated: {self.report_file}")
        self.generate_checklist_report(f"Anomaly: {issue}")

    def validate_action_response(self, action_name, response, check_id):
        if not response:
            detail = f"{action_name} command returned no response."
            self.mark_check(check_id, "FAIL", detail)
            return False, detail

        status = response.get("status")
        if status not in (None, "ok"):
            error_text = response.get("error") or f"status={status}"
            detail = f"{action_name} command failed: {error_text}"
            self.mark_check(check_id, "FAIL", detail)
            return False, detail

        detail = f"{action_name} command accepted."
        self.mark_check(check_id, "PASS", detail)
        return True, detail
    
    def validate_rejection_response(self, action_name, response, check_id):
        if not response:
            detail = f"{action_name} rejection check got no response."
            self.mark_check(check_id, "FAIL", detail)
            return False, detail
        
        status = response.get("status")
        if status != "error":
            detail = f"{action_name} was expected to be rejected, but status={status!r}."
            self.mark_check(check_id, "FAIL", detail)
            return False, detail
        
        reason = response.get("error") or response.get("message") or "no error text"
        detail = f"{action_name} was correctly rejected: {reason}"
        self.mark_check(check_id, "PASS", detail)
        return True, detail

    def validate_action_response_with_recovery(self, action_name, response, check_id):
        if not response:
            detail = f"{action_name} command returned no response."
            self.mark_check(check_id, "FAIL", detail)
            return False, detail, False

        status = response.get("status")
        if status not in (None, "ok"):
            error_text = response.get("error") or f"status={status}"
            detail = f"{action_name} command failed: {error_text}"
            if self.is_transient_action_failure(detail):
                self.log(f"Transient rejection detected for {action_name}: {detail}")
                return False, detail, True
            self.mark_check(check_id, "FAIL", detail)
            return False, detail, False

        detail = f"{action_name} command accepted."
        self.mark_check(check_id, "PASS", detail)
        return True, detail, False

    def reset_action_locks(self):
        self.last_action_step = None
        self.last_action_signature = None
        self.last_turn_step = None
        self.match_select_retry_count = 0
        self.transition_wait_count = 0
        self.stuck_start_time = None

    def is_transient_action_failure(self, detail):
        if not detail:
            return False
        lowered = detail.lower()
        tokens = [
            "only valid in playing phase",
            "only valid on player's turn",
            "only valid during selecthandcard",
            "only valid during matchhandcard",
            "only valid during decision step",
            "game is paused",
        ]
        return any(token in lowered for token in tokens)

    def recover_runtime_state(self, state, reason):
        if not isinstance(state, dict):
            return False, None, f"{reason}: invalid state payload"

        current_state = state
        phase = current_state.get("gamePhase")
        is_paused = current_state.get("isPaused") is True
        is_replay = current_state.get("isReplayMode") is True

        if is_replay:
            self.log(f"Recovery ({reason}): replay mode detected. Sending quit.")
            self.send_command("quit")
            quit_resp = self.get_response()
            if not quit_resp or quit_resp.get("status") not in (None, "ok"):
                err = (quit_resp or {}).get("error") or "no response"
                return False, None, f"Failed to exit replay mode: {err}"
            current_state = (quit_resp.get("state") or current_state)
            phase = current_state.get("gamePhase")
            is_paused = current_state.get("isPaused") is True

        if is_paused:
            self.log(f"Recovery ({reason}): game paused. Sending resume.")
            self.send_command("resume")
            resume_resp = self.get_response()
            if not resume_resp or resume_resp.get("status") not in (None, "ok"):
                err = (resume_resp or {}).get("error") or "no response"
                return False, None, f"Failed to resume paused game: {err}"
            current_state = (resume_resp.get("state") or current_state)
            if current_state.get("isPaused") is True:
                self.send_command("state")
                resume_poll = self.get_response()
                current_state = ((resume_poll or {}).get("state") or current_state)
            if current_state.get("isPaused") is True:
                return False, None, "Game stayed paused after resume recovery."

        phase = current_state.get("gamePhase")
        if phase in ("setup", "gameOver"):
            self.recovery_attempts += 1
            if self.recovery_attempts > self.max_recovery_attempts:
                return False, None, f"Recovery retry limit exceeded while in phase '{phase}'."

            self.log(f"Recovery ({reason}): phase is '{phase}'. Sending start.")
            self.send_command("start")
            start_resp = self.get_response()
            if not start_resp or "state" not in start_resp:
                return False, None, "Failed to recover with start command."

            if start_resp.get("status") not in (None, "ok"):
                err = start_resp.get("error") or start_resp.get("status")
                return False, None, f"start recovery failed: {err}"

            current_state = start_resp["state"]
            started_phase = current_state.get("gamePhase")
            if started_phase in ("setup", "gameOver"):
                return False, None, f"start recovery remained in phase '{started_phase}'."

            self.mark_check("game_started", "PASS", f"Recovered to active phase ({started_phase}) during {reason}.")
            self.reset_action_locks()
        else:
            self.recovery_attempts = 0

        return True, current_state, None
    
    def run_feature_smoke_checks(self):
        self.log("Running smoke checks (validateDeck/help/command-state/pause/resume/logs/quit)...")
        
        # 0) Deck validation action
        self.send_command("validateDeck")
        deck_resp = self.get_response()
        if not deck_resp:
            detail = "validateDeck command returned no response."
            self.mark_check("deck_validation_passed", "FAIL", detail)
            return False, detail
        if deck_resp.get("status") not in (None, "ok"):
            detail = f"validateDeck command failed: {deck_resp.get('error') or deck_resp.get('status')}"
            self.mark_check("deck_validation_passed", "FAIL", detail)
            return False, detail
        
        report = deck_resp.get("deckValidation") or {}
        if report.get("isValid") is not True:
            detail = f"validateDeck reported invalid definition: {report.get('errors')}"
            self.mark_check("deck_validation_passed", "FAIL", detail)
            return False, detail
        
        total_cards = report.get("totalCardCount")
        monthly_counts = report.get("monthlyCardCounts") or {}
        unique_counts = report.get("monthlyUniqueImageCounts") or {}
        
        def month_count(data, month):
            if isinstance(data, dict):
                return data.get(str(month), data.get(month))
            return None
        
        deck_issues = []
        if total_cards != 48:
            deck_issues.append(f"totalCardCount={total_cards}")
        for month in range(1, 13):
            if month_count(monthly_counts, month) != 4:
                deck_issues.append(f"month {month} cardCount={month_count(monthly_counts, month)}")
            if month_count(unique_counts, month) != 4:
                deck_issues.append(f"month {month} uniqueImageCount={month_count(unique_counts, month)}")
        
        if deck_issues:
            detail = "Deck validation structure check failed: " + ", ".join(deck_issues)
            self.mark_check("deck_validation_passed", "FAIL", detail)
            return False, detail
        self.mark_check("deck_validation_passed", "PASS", "Deck validated (48 cards, 4 cards and 4 unique images per month).")
        
        # 1) Help action
        self.send_command("help")
        help_resp = self.get_response()
        if not help_resp:
            detail = "help command returned no response."
            self.mark_check("help_action_available", "FAIL", detail)
            return False, detail
        if help_resp.get("status") not in (None, "ok"):
            detail = f"help command failed: {help_resp.get('error') or help_resp.get('status')}"
            self.mark_check("help_action_available", "FAIL", detail)
            return False, detail
        
        help_text = (help_resp.get("message") or "").lower()
        if any(token in help_text for token in ["score", "bright", "ribbon", "junk", "go"]):
            self.mark_check("help_action_available", "PASS", "Help summary returned with scoring keywords.")
        else:
            detail = "help command returned but scoring-related content was missing."
            self.mark_check("help_action_available", "FAIL", detail)
            return False, detail
        
        # 2) Invalid start should be rejected while game is active
        self.send_command("start")
        invalid_start_resp = self.get_response()
        success, detail = self.validate_rejection_response("start(active)", invalid_start_resp, "invalid_start_rejected")
        if not success:
            return False, detail
        
        # 3) Invalid go should be rejected outside decision state
        self.send_command("go")
        invalid_go_resp = self.get_response()
        success, detail = self.validate_rejection_response("go(non-decision)", invalid_go_resp, "invalid_go_rejected")
        if not success:
            return False, detail
        
        # 4) Pause action
        self.send_command("pause")
        pause_resp = self.get_response()
        success, detail = self.validate_action_response("pause", pause_resp, "pause_action_success")
        if not success:
            return False, detail
        
        paused_state = (pause_resp or {}).get("state") or {}
        if paused_state.get("isPaused") is True:
            self.mark_check("paused_state_observed", "PASS", "Pause response confirmed isPaused=true.")
        else:
            # One extra poll to tolerate delayed state propagation
            self.send_command("state")
            pause_poll_resp = self.get_response()
            pause_poll_state = (pause_poll_resp or {}).get("state") or {}
            if pause_poll_state.get("isPaused") is True:
                self.mark_check("paused_state_observed", "PASS", "State poll confirmed isPaused=true after pause.")
            else:
                detail = "Pause command succeeded but state never showed isPaused=true."
                self.mark_check("paused_state_observed", "FAIL", detail)
                return False, detail
        
        # 5) Resume action
        self.send_command("resume")
        resume_resp = self.get_response()
        success, detail = self.validate_action_response("resume", resume_resp, "resume_action_success")
        if not success:
            return False, detail
        
        resume_state = (resume_resp or {}).get("state") or {}
        if resume_state.get("isPaused") is False:
            self.mark_check("resume_action_success", "PASS", "Resume response confirmed isPaused=false.")
        else:
            self.send_command("state")
            resume_poll_resp = self.get_response()
            resume_poll_state = (resume_poll_resp or {}).get("state") or {}
            if resume_poll_state.get("isPaused") is False:
                self.mark_check("resume_action_success", "PASS", "State poll confirmed isPaused=false after resume.")
            else:
                detail = "Resume command succeeded but state stayed paused."
                self.mark_check("resume_action_success", "FAIL", detail)
                return False, detail
        
        # 6) Engine logs should be queryable
        self.send_command("logs")
        logs_resp = self.get_response()
        if not logs_resp:
            detail = "logs command returned no response."
            self.mark_check("engine_logs_available", "FAIL", detail)
            return False, detail
        if logs_resp.get("status") not in (None, "ok"):
            detail = f"logs command failed: {logs_resp.get('error') or logs_resp.get('status')}"
            self.mark_check("engine_logs_available", "FAIL", detail)
            return False, detail
        recent_logs = logs_resp.get("recentLogs")
        if not isinstance(recent_logs, list) or len(recent_logs) == 0:
            detail = "logs command returned no recent log entries."
            self.mark_check("engine_logs_available", "FAIL", detail)
            return False, detail
        if not any(("CMD" in line or "ACTION" in line or "ENGINE" in line) for line in recent_logs if isinstance(line, str)):
            detail = "logs command returned entries, but expected command/action traces were missing."
            self.mark_check("engine_logs_available", "FAIL", detail)
            return False, detail
        self.mark_check("engine_logs_available", "PASS", f"logs command returned {len(recent_logs)} entries with engine traces.")
        
        # 7) Quit action (returns to setup/gameOver)
        self.send_command("quit")
        quit_resp = self.get_response()
        success, detail = self.validate_action_response("quit", quit_resp, "quit_action_success")
        if not success:
            return False, detail
        
        quit_state = (quit_resp or {}).get("state") or {}
        quit_phase = quit_state.get("gamePhase")
        if quit_phase in ("setup", "gameOver"):
            self.mark_check("quit_state_observed", "PASS", f"Quit response moved phase to '{quit_phase}'.")
        else:
            self.send_command("state")
            quit_poll_resp = self.get_response()
            quit_poll_state = (quit_poll_resp or {}).get("state") or {}
            quit_poll_phase = quit_poll_state.get("gamePhase")
            if quit_poll_phase in ("setup", "gameOver"):
                self.mark_check("quit_state_observed", "PASS", f"State poll moved phase to '{quit_poll_phase}' after quit.")
            else:
                detail = f"Quit command succeeded but phase remained '{quit_poll_phase or quit_phase}'."
                self.mark_check("quit_state_observed", "FAIL", detail)
                return False, detail
        
        # Resume normal flow by starting a fresh active round.
        self.send_command("start")
        restart_resp = self.get_response()
        if not restart_resp or "state" not in restart_resp:
            detail = "Failed to restart game after quit smoke check."
            self.mark_check("game_started", "FAIL", detail)
            return False, detail
        
        restart_phase = restart_resp["state"].get("gamePhase")
        if restart_phase in ("setup", "gameOver"):
            detail = f"Restart after quit stayed in phase '{restart_phase}'."
            self.mark_check("game_started", "FAIL", detail)
            return False, detail
        
        self.mark_check("game_started", "PASS", f"Restart after quit entered active phase ({restart_phase}).")
        return True, "Feature smoke checks passed."

    def run_autonomous_loop(self):
        self.reset_round_checklist()
        if not self.connect():
            self.mark_check("runtime_error_free", "FAIL", "Connection to app failed before round start.")
            self.generate_checklist_report("Connection failure")
            return False

        self.game_count += 1
        self.log(f"--- Starting Round {self.game_count} ---")
        
        # Initial command to start game if in setup
        self.send_command("state")
        resp = self.get_response()

        if not resp or "state" not in resp:
            self.mark_check("state_polling_available", "FAIL", "Initial state request failed or malformed.")
            self.generate_anomaly_report("Communication Error", "Failed to get initial state from app.")
            return False

        initial_phase = resp["state"].get("gamePhase")
        self.mark_check("state_polling_available", "PASS", f"Initial state received (phase={initial_phase}).")
        
        if initial_phase in ["setup", "gameOver"]:
            self.mark_check("game_started", "PENDING", f"Initial phase={initial_phase}. Sending start command.")
            self.log("App is in setup/gameOver phase. Starting new game...")
            self.send_command("start")
            start_resp = self.get_response()

            if (not start_resp or "state" not in start_resp):
                self.mark_check("game_started", "FAIL", "No valid response after start command.")
                self.generate_anomaly_report("Communication Error", "No valid state response after start.")
                return False

            started_phase = start_resp["state"].get("gamePhase")
            if started_phase in ["setup", "gameOver"]:
                self.mark_check(
                    "game_started",
                    "FAIL",
                    f"Start command did not transition to active phase (phase={started_phase})."
                )
                self.generate_anomaly_report(
                    "Logic Error",
                    f"Expected active game phase after start, but got '{started_phase}'."
                )
                return False

            self.mark_check("game_started", "PASS", f"Game transitioned to active phase ({started_phase}).")
        else:
            self.mark_check("game_started", "PASS", f"Game already active in phase '{initial_phase}'.")
        
        smoke_ok, smoke_detail = self.run_feature_smoke_checks()
        if not smoke_ok:
            self.generate_anomaly_report("Feature Smoke Check Failed", smoke_detail)
            return False

        self.last_turn_step = None
        self.last_action_step = None 
        self.last_action_signature = None
        self.last_played_month = None
        self.match_select_retry_count = 0
        self.stuck_start_time = None
        self.transition_wait_count = 0
        self.recovery_attempts = 0
        
        while True:
            time.sleep(0.5) # Poll faster for robust testing
            self.send_command("state")
            resp = self.get_response()
            
            if not resp or "state" not in resp:
                self.mark_check("state_polling_available", "FAIL", "State polling failed during round.")
                self.generate_anomaly_report("Communication Error", "Failed to get valid state from app.")
                return False
                
            state = resp["state"]
            phase = state.get("gamePhase")
            current_player_idx = state.get("currentPlayerIndex")
            turn_step = state.get("turnStep")
            is_paused = state.get("isPaused") is True
            is_replay = state.get("isReplayMode") is True
            
            if phase == "gameOver":
                self.mark_check("game_over_detected", "PASS", "Detected gamePhase=gameOver.")
                if self.rule_checks["runtime_error_free"]["status"] == "PENDING":
                    self.mark_check("runtime_error_free", "PASS", "Round completed without anomaly.")
                self.generate_checklist_report("Round completed")
                self.log(f"Game Over detected. Round {self.game_count} finished.")
                return True

            if is_replay or is_paused or phase in ("setup",):
                recovered, recovered_state, recovery_error = self.recover_runtime_state(state, "main loop")
                if not recovered:
                    self.generate_anomaly_report("State Recovery Failed", recovery_error)
                    return False
                state = recovered_state
                phase = state.get("gamePhase")
                current_player_idx = state.get("currentPlayerIndex")
                turn_step = state.get("turnStep")
                is_paused = state.get("isPaused") is True

            if phase in ("dealing", "scoring"):
                self.log(f"Non-playable phase '{phase}' observed. Waiting for next poll.")
                self.stuck_start_time = None
                continue
            
            # Reset trackers if step or player changed
            if turn_step != self.last_turn_step:
                self.stuck_start_time = None
                self.last_turn_step = turn_step
                self.last_action_signature = None
                self.match_select_retry_count = 0
                self.transition_wait_count = 0 
            
            if current_player_idx != 0 and phase == "playing":
                if self.rule_checks["opponent_turn_detected"]["status"] == "PENDING":
                    self.mark_check(
                        "opponent_turn_detected",
                        "PASS",
                        f"Opponent turn observed at step '{turn_step}'."
                    )
                self.last_action_step = None 
                self.last_action_signature = None

            # Check for stuck state
            if current_player_idx == 0: # Agent's turn
                if phase != "playing":
                    self.log(f"Agent turn but phase is '{phase}'. Waiting for playable state.")
                    self.stuck_start_time = None
                    continue
                if is_paused:
                    self.log("Game is paused. Skipping stuck detection/action dispatch.")
                    self.stuck_start_time = None
                    continue
                if turn_step == self.last_action_step and self.last_action_signature is not None:
                    current_signature = self.make_action_signature(state)
                    if current_signature:
                        should_release_lock = False
                        if (
                            current_signature.get("phase") != self.last_action_signature.get("phase")
                            or current_signature.get("currentPlayerIndex") != self.last_action_signature.get("currentPlayerIndex")
                        ):
                            should_release_lock = True
                        elif turn_step == "selectHandCard":
                            previous_hand = self.last_action_signature.get("hand_count", 0)
                            previous_draw = self.last_action_signature.get("draw_count", 0)
                            current_hand = current_signature.get("hand_count", 0)
                            current_draw = current_signature.get("draw_count", 0)
                            # Handle reshuffle/restart cases where step name stays identical.
                            if current_hand > previous_hand or current_draw > previous_draw + 1:
                                should_release_lock = True
                        
                        if should_release_lock:
                            self.log("Detected round/phase reset while step name stayed same. Releasing action lock.")
                            self.last_action_step = None
                            self.last_action_signature = None
                if self.rule_checks["agent_turn_detected"]["status"] == "PENDING":
                    self.mark_check("agent_turn_detected", "PASS", f"Agent turn observed at step '{turn_step}'.")
                if self.stuck_start_time is None:
                    self.stuck_start_time = time.time()
                elif time.time() - self.stuck_start_time > self.stuck_threshold:
                    self.generate_anomaly_report("Stuck State", f"Agent turn step '{turn_step}' has not progressed for {self.stuck_threshold}s.")
                    return False
                
                # Take action based on turn step, but ONLY IF we haven't acted on this step yet
                if turn_step != self.last_action_step:
                    if not self.act_on_current_state(state):
                        self.log("Stopping loop due to detected fatal error.")
                        return False
                else:
                    self.log(f"Already acted on step '{turn_step}'. Waiting for transition...")
            else:
                self.log(f"Opponent turn (Phase: {phase}, Step: {turn_step}, Msg: {state.get('message')})...")
                self.stuck_start_time = None

    def act_on_current_state(self, state):
        phase = state.get("gamePhase")
        if phase != "playing":
            self.log(f"Skipping action dispatch: phase is '{phase}'.")
            return True
        if state.get("currentPlayerIndex") != 0:
            return True
        if state.get("isPaused") is True:
            self.log("State is paused. Waiting for resume...")
            return True
        
        turn_step = state.get("turnStep")
        players = state.get("players", [])
        hand = players[0].get("handCards", []) if players else []
        
        if turn_step == "selectHandCard":
            if self.rule_checks["select_hand_step_detected"]["status"] == "PENDING":
                self.mark_check("select_hand_step_detected", "PASS", "Observed selectHandCard step.")
            if hand:
                card = hand[0]
                self.log(f"Acting: Playing hand card {card.get('month')} month (ID: {card.get('id')})")
                self.send_command("play", cardId=card.get("id"))
                resp = self.get_response()
                success, detail, recoverable_fail = self.validate_action_response_with_recovery("play", resp, "play_action_success")
                if not success:
                    if recoverable_fail:
                        self.reset_action_locks()
                        return True
                    self.generate_anomaly_report("Action Failed", detail)
                    return False
                self.last_played_month = card.get("month")
                action_state = (resp or {}).get("state") or state
                self.last_action_step = turn_step
                self.last_action_signature = self.make_action_signature(action_state)
                return True
            else:
                wait_count = getattr(self, 'transition_wait_count', 0)
                if wait_count < 3:
                    self.log(f"Waiting for hand-play transition... ({wait_count+1})")
                    self.transition_wait_count = wait_count + 1
                    return True
                else:
                    self.mark_check(
                        "play_action_success",
                        "FAIL",
                        "selectHandCard step repeated but hand remained empty."
                    )
                    self.generate_anomaly_report("Logic Error", "It's my turn to select a card, but hand is empty after multiple polls!")
                    return False

        elif turn_step == "matchHandCard" or turn_step == "selectTableCard":
            table_cards = state.get("tableCards", [])
            if table_cards:
                pending = state.get("pendingMatchCard")
                pending_month = pending.get("month") if pending else self.last_played_month
                target = table_cards[0]
                if pending_month is not None:
                    matches = [c for c in table_cards if c.get("month") == pending_month]
                    if not matches:
                        detail = f"matchHandCard expected month={pending_month}, but no matching table card was found."
                        self.mark_check("table_selection_handled", "FAIL", detail)
                        self.generate_anomaly_report("Logic Error", detail)
                        return False
                    target = matches[0]
                
                self.log(f"Acting: Selecting table card (ID: {target.get('id')})")
                self.send_command("select", tableCardId=target.get('id'))
                resp = self.get_response()
                success, detail, recoverable_fail = self.validate_action_response_with_recovery("select", resp, "table_selection_handled")
                if not success:
                    if recoverable_fail:
                        self.reset_action_locks()
                        return True
                    self.generate_anomaly_report("Action Failed", detail)
                    return False
                next_step = ((resp or {}).get("state") or {}).get("turnStep")
                if next_step == turn_step:
                    self.match_select_retry_count += 1
                    if self.match_select_retry_count >= 4:
                        detail = "select command kept returning without step transition from matchHandCard."
                        self.mark_check("table_selection_handled", "FAIL", detail)
                        self.generate_anomaly_report("Logic Error", detail)
                        return False
                    self.last_action_step = None
                    self.last_action_signature = None
                    self.log("Table select acknowledged but step unchanged. Will retry on next poll.")
                else:
                    self.match_select_retry_count = 0
                    self.last_action_step = turn_step
                    action_state = ((resp or {}).get("state") or state)
                    self.last_action_signature = self.make_action_signature(action_state)
                return True
            else:
                self.mark_check("table_selection_handled", "FAIL", "Table selection step appeared with empty table.")
                self.generate_anomaly_report("Logic Error", "It's my turn to select a table card, but table is empty!")
                return False

        elif turn_step == "decision" or turn_step == "decideGoStop":
            if self.rule_checks["decision_step_detected"]["status"] == "PENDING":
                self.mark_check(
                    "decision_step_detected",
                    "PASS",
                    f"Observed decision step '{turn_step}'."
                )
            self.log("Acting: Declaring STOP to finish test.")
            self.send_command("stop")
            resp = self.get_response()
            success, detail, recoverable_fail = self.validate_action_response_with_recovery("stop", resp, "stop_action_success")
            if not success:
                if recoverable_fail:
                    self.reset_action_locks()
                    return True
                self.generate_anomaly_report("Action Failed", detail)
                return False
            action_state = (resp or {}).get("state") or state
            self.last_action_step = turn_step
            self.last_action_signature = self.make_action_signature(action_state)
            return True
        
        return True 

    def close(self):
        if self.sock:
            self.sock.close()

def wait_for_restart(timeout=5):
    print(f"\nGame finished. Restarting in {timeout} seconds...")
    print("Press [Enter] to stop testing, or wait to continue automatically.")
    
    start_time = time.time()
    while time.time() - start_time < timeout:
        # Check if any input is received
        if select.select([sys.stdin], [], [], 0.1)[0]:
            sys.stdin.readline()
            return False # Means "Stop"
        
        remaining = int(timeout - (time.time() - start_time))
        sys.stdout.write(f"\rRestarting in {remaining}s... ")
        sys.stdout.flush()
        time.sleep(0.5)
    
    print("\nRestarting now...")
    return True

if __name__ == "__main__":
    agent = GoStopAgent()
    try:
        while True:
            success = agent.run_autonomous_loop()
            agent.close() # Close connection after each game
            
            if not success:
                print("\nLoop stopped due to error.")
                break
                
            if not wait_for_restart():
                print("\nStopped by user.")
                break
                
    except KeyboardInterrupt:
        print("\nStopped by user (Ctrl+C).")
    finally:
        agent.close()
