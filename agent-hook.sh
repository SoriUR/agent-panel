#!/bin/bash
# Хук Claude Code / Codex для LidAwake (ставит сам LidAwake из своего бандла, при включении режима): «агент сейчас работает».
#   lidawake-agent-hook busy   — UserPromptSubmit: ход начался → маркер
#   lidawake-agent-hook idle   — Stop / StopFailure / SessionEnd: ход кончился → маркера нет
# Маркер: ~/.local/state/lidawake/busy/<session_id> с pid процесса агента и путём к транскрипту.
# LidAwake игнорирует маркер, если pid мёртв или транскрипт давно не менялся (Ctrl+C не шлёт Stop).
# Молчит в stdout: вывод UserPromptSubmit попадает в контекст модели.

DIR="$HOME/.local/state/lidawake/busy"
input=$(cat)
# plutil, не jq: он есть в любой macOS.
field() { plutil -extract "$1" raw -o - - <<<"$input" 2>/dev/null; }
sid=$(field session_id)
[ -z "$sid" ] && exit 0

if [ "$1" != "busy" ]; then
  rm -f "$DIR/$sid"
  exit 0
fi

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

mkdir -p "$DIR"
printf 'pid=%s\nagent=%s\ntranscript=%s\n' "$pid" "$agent" \
  "$(field transcript_path)" > "$DIR/$sid"
exit 0
