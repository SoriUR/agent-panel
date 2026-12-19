#!/bin/zsh -f
# Claude Code / Codex hook for Agent Panel: "agent is working" and "agent is waiting for the user". Agent Panel itself
# (AgentSetup in main.swift) installs it from its bundle to ~/.local/bin/agent-panel-agent-hook and wires it into the agents' settings.
# The argument says what happened:
#   busy           — UserPromptSubmit: a turn started. Claude Code also sends it when a background subagent returns its report.
#   idle           — Stop / StopFailure / Interrupt / SessionEnd: the turn ended. Claude Code's Stop carries
#                    background_tasks: if it lists anything, the session waits for background work — the turn marker stays.
#   subagent-start — SubagentStart: a subagent started or resumed.
#   subagent-stop  — SubagentStop: a subagent finished.
#   wait           — PermissionRequest (both agents), Elicitation (Claude Code): a dialog is open, the agent waits for the user.
#   resume         — PostToolUse / PostToolUseFailure / ElicitationResult (Claude Code), PreToolUse / PostToolUse (Codex):
#                    the agent moved on, so the dialog is closed. busy, idle and subagent-stop also clear "waiting".
# Silent on stdout: UserPromptSubmit output goes into the model's context.
#
# ORDERING. Every hook entry is async: the agent starts hooks in event order, but a fast late hook may finish
# before a slow early one (busy/wait look up the agent process with ps). So every hook first takes its start
# time ($EPOCHREALTIME, no processes), and:
#   - a marker stores the start time of the hook that wrote it (at=); a clearing hook leaves a newer marker alone;
#   - a clearing hook leaves a "cleared at" note — gone/<folder>.<name>; a writing hook doesn't write if the clearing is newer.
# What remains is a sub-millisecond window between process start and reading the clock.
#
# MARKER CONTRACT — read by AgentActivity in main.swift; change both places together.
#   folders  ~/.local/state/agent-panel/busy/     — working
#            ~/.local/state/agent-panel/waiting/  — waiting for the user
#            ~/.local/state/agent-panel/gone/     — internal "cleared at" notes; Agent Panel sweeps old ones
#   file     <session_id>             — the main agent
#            <session_id>.<agent_id>  — a subagent of that session (Codex tool events carry no agent_id:
#                                       a Codex subagent's "waiting" is written for the session)
#   lines    pid=<pid of the claude|codex process>
#            agent=claude|codex
#            transcript=<file whose freshness is the sign of life>
#            at=<start time of the hook that wrote it>
#   A session is busy while any of its files exists in either folder. A file doesn't count if its pid is dead (Agent Panel
#   deletes it) or neither it nor the transcript changed for: busy — 30 min (Ctrl+C or a crashed subagent send no "stop"),
#   waiting — 2 h (a dialog may sit while nobody is at the Mac).
#   Agent Panel watches busy/ and waiting/ (file added/removed) and redraws the icon right away, without waiting for a tick.

zmodload zsh/datetime
now=$EPOCHREALTIME
zmodload -F zsh/files b:zf_rm b:zf_mkdir

STATE="$HOME/.local/state/agent-panel"
DIR="$STATE/busy"
WDIR="$STATE/waiting"
GONE="$STATE/gone"
IFS= read -r -d '' input
# plutil, not jq: it ships with every macOS. For an array, `raw` prints the element count.
field() { plutil -extract "$1" raw -o - - <<<"$input" 2>/dev/null }
sid=${"$(field session_id)"//[^A-Za-z0-9_-]/}
[[ -z $sid ]] && exit 0
aid=${"$(field agent_id)"//[^A-Za-z0-9_-]/}
key="$sid${aid:+.$aid}"

# REPLY = the time in a file: a marker's at= line or the whole "cleared at" note; 0 if there is no file.
stamp() {
  REPLY=0
  [[ -f $1 ]] || return 0
  local line
  while IFS= read -r line; do
    case $line in
      at=*) REPLY=${line#at=}; return 0 ;;
      [0-9]*) REPLY=$line; return 0 ;;
    esac
  done < $1
}

# Remove a marker unless a newer hook wrote it; remember when it was removed.
unmark() {
  local marker=$1 gone="$GONE/${1:h:t}.${1:t}"
  stamp $marker; (( REPLY > now )) && return 0
  zf_rm -f $marker
  stamp $gone; (( REPLY >= now )) && return 0
  zf_mkdir -p $GONE
  print -r -- $now > $gone
}

case $1 in
  resume)
    unmark "$WDIR/$key"
    exit 0 ;;
  idle)
    if [[ "$(field background_tasks)" == <1-> ]]; then
      [[ -f "$DIR/$sid" ]] && touch "$DIR/$sid"
    else
      unmark "$DIR/$sid"
    fi
    unmark "$WDIR/$sid"
    # Interrupt and session end cut subagents off too: their "waiting" can no longer be answered either.
    case "$(field hook_event_name)" in
      Interrupt|SessionEnd) for f in "$WDIR/$sid".*(N); do unmark $f; done ;;
    esac
    exit 0 ;;
  subagent-stop)
    [[ -z $aid ]] && exit 0
    unmark "$DIR/$sid.$aid"
    unmark "$WDIR/$sid.$aid"
    exit 0 ;;
  busy)
    unmark "$WDIR/$sid"
    marker="$DIR/$sid" ;;
  subagent-start)
    [[ -z $aid ]] && exit 0
    marker="$DIR/$sid.$aid" ;;
  wait) marker="$WDIR/$key" ;;
  *) exit 0 ;;
esac

# The nearest claude/codex ancestor: its life is the session's life.
pid=$PPID agent=""
for _ in {1..10}; do
  [[ -z $pid ]] || (( pid <= 1 )) && break
  comm=$(ps -p $pid -o comm= 2>/dev/null)
  case ${comm:t} in
    claude|codex) agent=${comm:t}; break ;;
  esac
  pid=${"$(ps -p $pid -o ppid= 2>/dev/null)"// /}
done
[[ -z $agent ]] && exit 0

transcript=$(field transcript_path)
# Claude Code writes a subagent next to its session: <session>/subagents/agent-<id>.jsonl. Codex: the session transcript.
if [[ -n $aid && $1 != busy && $agent == claude && -n $transcript ]]; then
  transcript="${transcript%.jsonl}/subagents/agent-${aid#agent-}.jsonl"
fi

# A clearing that happened after this hook started wins over its write.
stamp "$GONE/${marker:h:t}.${marker:t}"; (( REPLY > now )) && exit 0
zf_mkdir -p ${marker:h}
print -r -- "pid=$pid
agent=$agent
transcript=$transcript
at=$now" > $marker
exit 0
