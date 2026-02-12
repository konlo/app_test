# GoStop Rule Checklist Report
Generated at: 2026-02-11 23:43:59
Round: 0
Reason: Connection failure

Overall required checks: FAIL

| Check ID | Required | Status | Description | Last Detail |
| --- | --- | --- | --- | --- |
| state_polling_available | Yes | PENDING | Agent can query and parse game state via socket JSON. | Not checked yet. |
| game_started | Yes | PENDING | From setup/gameOver, a new game can start and move into active phase. | Not checked yet. |
| deck_validation_passed | Yes | PENDING | Deck has 48 cards and each month has 4 distinct image slots. | Not checked yet. |
| invalid_start_rejected | Yes | PENDING | start command is rejected while game is already active. | Not checked yet. |
| invalid_go_rejected | Yes | PENDING | go command is rejected when not in valid decision state. | Not checked yet. |
| engine_logs_available | Yes | PENDING | logs command returns internal game debug entries. | Not checked yet. |
| agent_turn_detected | Yes | PENDING | Agent observes at least one turn where currentPlayerIndex is 0. | Not checked yet. |
| select_hand_step_detected | Yes | PENDING | Turn flow includes selectHandCard for agent. | Not checked yet. |
| play_action_success | Yes | PENDING | Agent can send play(cardId) successfully. | Not checked yet. |
| table_selection_handled | No | PENDING | When match/select table step appears, select(tableCardId) succeeds. | Not checked yet. |
| opponent_turn_detected | Yes | PENDING | At least one opponent turn is observed. | Not checked yet. |
| decision_step_detected | Yes | PENDING | decision or decideGoStop step is reached. | Not checked yet. |
| stop_action_success | Yes | PENDING | Agent can send stop command successfully. | Not checked yet. |
| help_action_available | Yes | PENDING | Agent can fetch game rules/scoring summary via help action. | Not checked yet. |
| pause_action_success | Yes | PENDING | Agent can pause the game through API command. | Not checked yet. |
| paused_state_observed | Yes | PENDING | After pause command, state includes isPaused=true. | Not checked yet. |
| resume_action_success | Yes | PENDING | Agent can resume the game and clear paused state. | Not checked yet. |
| quit_action_success | Yes | PENDING | Agent can quit current game to menu/setup state. | Not checked yet. |
| quit_state_observed | Yes | PENDING | After quit command, state transitions to setup or gameOver. | Not checked yet. |
| game_over_detected | Yes | PENDING | Round ends with gamePhase = gameOver. | Not checked yet. |
| runtime_error_free | Yes | FAIL | No stuck state, communication failure, or action fatal error occurred. | Connection to app failed before round start. |

## Checked (PASS)
- None

## Not Satisfied (FAIL/PENDING)
- [FAIL] runtime_error_free: Connection to app failed before round start.
- [PENDING] state_polling_available: Not checked yet.
- [PENDING] game_started: Not checked yet.
- [PENDING] deck_validation_passed: Not checked yet.
- [PENDING] invalid_start_rejected: Not checked yet.
- [PENDING] invalid_go_rejected: Not checked yet.
- [PENDING] engine_logs_available: Not checked yet.
- [PENDING] agent_turn_detected: Not checked yet.
- [PENDING] select_hand_step_detected: Not checked yet.
- [PENDING] play_action_success: Not checked yet.
- [PENDING] table_selection_handled: Not checked yet.
- [PENDING] opponent_turn_detected: Not checked yet.
- [PENDING] decision_step_detected: Not checked yet.
- [PENDING] stop_action_success: Not checked yet.
- [PENDING] help_action_available: Not checked yet.
- [PENDING] pause_action_success: Not checked yet.
- [PENDING] paused_state_observed: Not checked yet.
- [PENDING] resume_action_success: Not checked yet.
- [PENDING] quit_action_success: Not checked yet.
- [PENDING] quit_state_observed: Not checked yet.
- [PENDING] game_over_detected: Not checked yet.

## Check Event Log
```text
[23:43:59] runtime_error_free requested=FAIL stored=FAIL detail=Connection to app failed before round start.
```

================================================================================

