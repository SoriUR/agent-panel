#!/bin/bash
# Хук Claude Code / Codex для Agent Panel: «агент сейчас работает». Ставит сам Agent Panel (AgentSetup в main.swift)
# из своего бандла в ~/.local/bin/agent-panel-agent-hook и прописывает в настройки агентов. Аргумент — что случилось:
#   busy           — UserPromptSubmit: ход начался. Claude Code шлёт его и когда фоновый субагент вернулся с отчётом.
#   idle           — Stop / StopFailure / Interrupt / SessionEnd: ход кончился. Stop у Claude Code несёт
#                    background_tasks: если там что-то есть, сессия ждёт фоновую работу — маркер хода остаётся.
#   subagent-start — SubagentStart: субагент запущен или продолжен.
#   subagent-stop  — SubagentStop: субагент закончил.
# Молчит в stdout: вывод UserPromptSubmit попадает в контекст модели.
#
# КОНТРАКТ МАРКЕРА — его читает AgentActivity в main.swift, менять оба места вместе.
#   каталог  ~/.local/state/agent-panel/busy/
#   файл     <session_id>             — идёт ход основного агента
#            <session_id>.<agent_id>  — работает субагент этой сессии
#   строки   pid=<pid процесса claude|codex>
#            agent=claude|codex
#            transcript=<файл, чья свежесть — признак жизни>
#   Сессия занята, пока есть хоть один её файл. Файл не в счёт, если pid мёртв (Agent Panel его удалит)
#   или ни он, ни transcript не менялись 30 мин (Ctrl+C, упавший субагент не шлют «стоп»).

DIR="$HOME/.local/state/agent-panel/busy"
input=$(cat)
# plutil, не jq: он есть в любой macOS. Для массива `raw` печатает число элементов.
field() { plutil -extract "$1" raw -o - - <<<"$input" 2>/dev/null; }
sid=$(field session_id | tr -cd 'A-Za-z0-9_-')
[ -z "$sid" ] && exit 0
aid=$(field agent_id | tr -cd 'A-Za-z0-9_-')

case "$1" in
  idle)
    if [ "$(field background_tasks)" -gt 0 ] 2>/dev/null; then
      [ -f "$DIR/$sid" ] && touch "$DIR/$sid"
    else
      rm -f "$DIR/$sid"
    fi
    exit 0 ;;
  subagent-stop)
    [ -n "$aid" ] && rm -f "$DIR/$sid.$aid"
    exit 0 ;;
  busy) marker="$DIR/$sid" ;;
  subagent-start)
    [ -z "$aid" ] && exit 0
    marker="$DIR/$sid.$aid" ;;
  *) exit 0 ;;
esac

# Ближайший предок claude/codex — его жизнь и есть жизнь сессии.
pid="$PPID" agent=""
for _ in 1 2 3 4 5 6 7 8 9 10; do
  { [ -z "$pid" ] || [ "$pid" -le 1 ]; } && break
  comm=$(basename "$(ps -p "$pid" -o comm= 2>/dev/null)")
  case "$comm" in
    claude|codex) agent="$comm"; break ;;
  esac
  pid=$(ps -p "$pid" -o ppid= 2>/dev/null | tr -d ' ')
done
[ -z "$agent" ] && exit 0

transcript=$(field transcript_path)
# Claude Code пишет субагента рядом с сессией: <сессия>/subagents/agent-<id>.jsonl. У Codex — транскрипт сессии.
if [ "$1" = "subagent-start" ] && [ "$agent" = "claude" ] && [ -n "$transcript" ]; then
  transcript="${transcript%.jsonl}/subagents/agent-${aid#agent-}.jsonl"
fi

mkdir -p "$DIR"
printf 'pid=%s\nagent=%s\ntranscript=%s\n' "$pid" "$agent" "$transcript" > "$marker"
exit 0
