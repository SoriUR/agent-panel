# LidAwake

Иконка в меню-баре: включает/выключает «ноут не засыпает при закрытой крышке» (`pmset -a disablesleep`).

- Клик по иконке — меню: тумблеры, лимиты, автозапуск, выход.
- Лимиты — Claude и ChatGPT/Codex в % по окнам (5ч / неделя), обновляются при открытии меню. Какие показывать — галочки в «Список провайдеров ▸»; новый провайдер = запись в `UsageLimits.providers`. Берутся недокументированные эндпоинты (`api.anthropic.com/api/oauth/usage`, `chatgpt.com/backend-api/wham/usage`) с токенами из логинов CLI (Keychain `Claude Code-credentials`, `~/.codex/auth.json`). Токены не обновляем сами — «токен протух» лечится запуском `claude` / `codex`.
- Ноут без бейджа-солнца — засыпает как обычно. Ноут с солнцем — НЕ засыпает (в рюкзаке греется, батарея садится).
- В меню второй пункт «Не засыпать от бездействия» — как `caffeinate -i`: IOPM-ассерт `PreventUserIdleSystemSleep`, без sudo; экран гаснет по своему таймеру, система не спит. Бейдж — чашка слева; у режима «выключить после агентов» — значок питания в центре экрана ноутбука. Не сохраняется между запусками, снимается при выходе.
- Пункт «Выключить Mac, когда агенты закончат работу» — разовый, после перезапуска LidAwake всегда снят. Пока стоит и в терминальном Claude Code / Codex идёт ход, LidAwake держит `disablesleep 1` (с закрытой крышкой не уснёт раньше времени). Последний ход кончился → окно с отсчётом 60 с и «Отмена» (новый ход агента тоже отменяет) → мягкое выключение (`loginwindow` «aevtshut», приложение может отказать) → через минуту, если Mac ещё жив, `sudo shutdown -h now` (несохранённое пропадёт). Срабатывает только после перехода «работают → закончили», увиденного при включённой галочке.
  - Всё настраивается само при включении галочки (идемпотентно, `AgentSetup` в коде): права root — окно пароля; хук `agent-hook.sh` из бандла → `~/.local/bin/lidawake-agent-hook` (`busy` на UserPromptSubmit, `idle` на Stop/StopFailure/SessionEnd); записи в `~/.claude/settings.json` и `~/.codex/hooks.json`, перед правкой — `*.lidawake-backup`.
  - Доверие Codex к своим (только своим) хукам LidAwake пишет сам: `[hooks.state."<realpath hooks.json>:<event>:<group>:<handler>"] trusted_hash` в `~/.codex/config.toml`. Хеш = sha256 компактного JSON с сортированными ключами `{"event_name":…,"hooks":[{"async":false,"command":…,"timeout":600 (session_end: 1),"type":"command"}]}` — codex-rs `hook_hash`, проверено на 0.160 против хешей самого Codex. Сменят алгоритм — Codex просто спросит «Trust all».
  - Маркеры — `~/.local/state/lidawake/busy/<session_id>`. Хук парсит JSON через `plutil`, jq не нужен.
  - Маркер не считается, если процесс агента умер или транскрипт не менялся 30 мин (Ctrl+C не шлёт Stop). Не видны: десктоп-чат, фоновые задачи Claude после конца хода, `/loop` между тиками.

## Установка

```sh
./build.sh install                                   # собрать и положить в ~/Applications, запустить
```

Права root (`pmset disablesleep`, `shutdown -h now`) LidAwake просит сам: при первом включении режима, которому они нужны, — окно «Разрешить…» → стандартный пароль macOS → правило `/etc/sudoers.d/lidawake` под текущего пользователя (текст — `Privileges.rule`, проверяется `visudo -cf` до установки). Добавил команду в `Privileges.commands` — режим сам попросит переустановить.

## Проверка

```sh
pmset -g | grep SleepDisabled   # 1 = не засыпает, 0 = засыпает
pmset -g assertions | grep LidAwake   # есть строка = «не засыпать от бездействия» включён
ls ~/.local/state/lidawake/busy       # маркеры агентов, у которых сейчас идёт ход
```

## Удаление

```sh
pkill -x LidAwake; rm -rf ~/Applications/LidAwake.app; sudo rm /etc/sudoers.d/lidawake; sudo pmset -a disablesleep 0
```
