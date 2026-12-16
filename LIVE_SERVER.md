# Локальный автообновляемый сервер (`start_live.sh`)

Инструкция по запуску локального HTTP-сервера с автосинхронизацией из GitHub для просмотра `universe_map.html` на ПК и с телефона в локальной сети (Opera и др.).

## 1. Подготовка (`.env`)

Файл `.env` игнорируется гитом (`.gitignore`). Если нужен токен (например, для приватного репо или `git push`), скопируй шаблон `.env.example` в `.env` и впиши GitHub PAT:

```bash
cp .env.example .env
```

`start_live.sh` понимает оба формата в `.env`:
- `GITHUB_TOKEN=github_pat_...`
- или просто сам токен одной строкой без `GITHUB_TOKEN=`.

Если `.env` пустой или отсутствует, скрипт делает обычный публичный `git pull --ff-only origin main`.

## 2. Запуск и остановка в WSL

Рабочая директория в WSL: `/home/dikanevn/THE-REAWAKENING-PROJECT`

- **Запуск в фоне** (порт по умолчанию `5175`, интервал синка `3` сек):
  ```bash
  cd ~/THE-REAWAKENING-PROJECT
  chmod +x start_live.sh
  setsid nohup ./start_live.sh </dev/null >.start_live.log 2>&1 &
  echo $! > .start_live.pid
  ```
- **Запуск на другом порту** (если `5175` занят):
  ```bash
  PORT=5176 setsid nohup ./start_live.sh </dev/null >.start_live.log 2>&1 &
  ```
- **Остановка:**
  ```bash
  pkill -f start_live.sh
  ```
- **Проверка процессов и лога:**
  ```bash
  ps -ef | grep -E "start_live|http\.server" | grep -v grep
  cat ~/THE-REAWAKENING-PROJECT/.start_live.log
  curl -sI http://127.0.0.1:5175/universe_map.html
  ```

### Как работает `start_live.sh`
1. Каждые 3 секунды проверяет `git status --porcelain`. Если локальных незакоммиченных правок нет — делает `git pull --ff-only --quiet origin main`. Если локальные правки есть — тик пропускается, чтобы ничего не потерять.
2. Параллельно поднимает `python3 -m http.server 5175 --bind 0.0.0.0`.
3. При остановке (`INT` / `TERM`) корректно завершает оба процесса.

> Примечание по порту: `5174` на основной машине занят `nonogram-lan-relay.mjs`, поэтому по умолчанию используется `5175`.

## 3. Доступ с телефона по локальной сети (Windows + WSL2 `networkingMode=mirrored`)

На хосте с включённым `networkingMode=mirrored` в `C:\Users\<user>\.wslconfig`:
- `netsh interface portproxy` **не нужен** (и конфликтует с `--bind 0.0.0.0` в WSL).
- Входящие LAN-соединения в WSL блокируются Hyper-V Firewall (`DefaultInboundAction = Block`), поэтому один раз нужно разрешить порт `5175` в **PowerShell от имени администратора**:

```powershell
New-NetFirewallHyperVRule -Name "WSL-HTTP-5175" -DisplayName "WSL HTTP 5175" -Direction Inbound -VMCreatorId '{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}' -Protocol TCP -LocalPorts 5175 -Action Allow
New-NetFirewallRule -DisplayName "THE-REAWAKENING-PROJECT 5175" -Direction Inbound -Protocol TCP -LocalPort 5175 -Action Allow
```

Узнать текущий LAN IP хоста Windows:
```powershell
Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -eq 'Ethernet' -or $_.InterfaceAlias -like '*Wi-Fi*' } | Select-Object InterfaceAlias, IPAddress
```

## 4. Ссылки

- **На ПК:** `http://127.0.0.1:5175/universe_map.html`
- **С телефона (LAN):** `http://<LAN_IP>:5175/universe_map.html` (текущий IP хоста: `http://192.168.0.152:5175/universe_map.html`)

> В режиме `networkingMode=mirrored` запрос с самого Windows-хоста на свой же `<LAN_IP>:5175` может уходить в таймаут (hairpin), это нормально — проверяй локально через `127.0.0.1:5175`, а по `<LAN_IP>:5175` открывай с телефона или из WSL.
