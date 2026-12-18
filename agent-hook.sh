#!/bin/zsh -f
# Хук Claude Code / Codex для Agent Panel: «агент работает» и «агент ждёт пользователя». Ставит сам Agent Panel
# (AgentSetup в main.swift) из своего бандла в ~/.local/bin/agent-panel-agent-hook и прописывает в настройки агентов.
# Аргумент — что случилось:
#   busy           — UserPromptSubmit: ход начался. Claude Code шлёт его и когда фоновый субагент вернулся с отчётом.
#   idle           — Stop / StopFailure / Interrupt / SessionEnd: ход кончился. Stop у Claude Code несёт
#                    background_tasks: если там что-то есть, сессия ждёт фоновую работу — маркер хода остаётся.
#   subagent-start — SubagentStart: субагент запущен или продолжен.
#   subagent-stop  — SubagentStop: субагент закончил.
#   wait           — PermissionRequest (оба агента), Elicitation (Claude Code): открыт диалог, агент ждёт пользователя.
#   resume         — PostToolUse / PostToolUseFailure / ElicitationResult (Claude Code), PreToolUse / PostToolUse (Codex):
#                    агент пошёл дальше, значит диалог закрыт. Ещё «ждёт» снимают busy, idle, subagent-stop.
# Молчит в stdout: вывод UserPromptSubmit попадает в контекст модели.
#
# ПОРЯДОК. Все записи хука фоновые (async): агент запускает хуки по порядку событий, но быстрый поздний хук может
# закончить раньше медленного раннего (busy/wait ищут процесс агента через ps). Поэтому каждый хук первым делом
# берёт время своего старта ($EPOCHREALTIME, без процессов), и:
#   - маркер хранит время записавшего хука (at=); снимающий хук не трогает маркер новее себя;
#   - снимающий хук оставляет «снято в» — gone/<каталог>.<имя>; пишущий хук не пишет, если снятие новее его.
# Остаётся окно в доли миллисекунды между стартом процесса и чтением часов.
#
# КОНТРАКТ МАРКЕРОВ — их читает AgentActivity в main.swift, менять оба места вместе.
#   каталоги ~/.local/state/agent-panel/busy/     — работает
#            ~/.local/state/agent-panel/waiting/  — ждёт пользователя
#            ~/.local/state/agent-panel/gone/     — служебные «снято в»; Agent Panel чистит старые
#   файл     <session_id>             — основной агент
#            <session_id>.<agent_id>  — субагент этой сессии (у Codex в событиях инструментов agent_id нет:
#                                       «ждёт» субагента Codex пишется на сессию)
#   строки   pid=<pid процесса claude|codex>
#            agent=claude|codex
#            transcript=<файл, чья свежесть — признак жизни>
#            at=<время старта записавшего хука>
#   Сессия занята, пока есть хоть один её файл в любом из двух каталогов. Файл не в счёт, если pid мёртв (Agent Panel
#   его удалит) или ни он, ни transcript не менялись: busy — 30 мин (Ctrl+C, упавший субагент не шлют «стоп»),
#   waiting — 2 ч (диалог может висеть, пока человек не у Mac).
#   Agent Panel следит за busy/ и waiting/ (появился/исчез файл) и перерисовывает иконку сразу, без тика.

zmodload zsh/datetime
now=$EPOCHREALTIME
zmodload -F zsh/files b:zf_rm b:zf_mkdir

STATE="$HOME/.local/state/agent-panel"
DIR="$STATE/busy"
WDIR="$STATE/waiting"
GONE="$STATE/gone"
IFS= read -r -d '' input
# plutil, не jq: он есть в любой macOS. Для массива `raw` печатает число элементов.
field() { plutil -extract "$1" raw -o - - <<<"$input" 2>/dev/null }
sid=${"$(field session_id)"//[^A-Za-z0-9_-]/}
[[ -z $sid ]] && exit 0
aid=${"$(field agent_id)"//[^A-Za-z0-9_-]/}
key="$sid${aid:+.$aid}"

# REPLY = время из файла: строка at= маркера или всё содержимое «снято в»; 0, если файла нет.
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

# Снять маркер, если его не записал хук новее этого; запомнить, когда сняли.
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
    # Прерывание и конец сессии обрывают и субагентов: их «ждёт» тоже больше не ответить.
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

# Ближайший предок claude/codex — его жизнь и есть жизнь сессии.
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
# Claude Code пишет субагента рядом с сессией: <сессия>/subagents/agent-<id>.jsonl. У Codex — транскрипт сессии.
if [[ -n $aid && $1 != busy && $agent == claude && -n $transcript ]]; then
  transcript="${transcript%.jsonl}/subagents/agent-${aid#agent-}.jsonl"
fi

# Снятие, случившееся позже старта этого хука, важнее его записи.
stamp "$GONE/${marker:h:t}.${marker:t}"; (( REPLY > now )) && exit 0
zf_mkdir -p ${marker:h}
print -r -- "pid=$pid
agent=$agent
transcript=$transcript
at=$now" > $marker
exit 0
