#!/bin/bash
set -euo pipefail

YELLOW='\033[1;33m'
GREEN='\033[1;32m'
CYAN='\033[1;36m'
WHITE='\033[1;37m'
NC='\033[0m'

echo -e "${YELLOW}  ▄▄█████▄▄   ${WHITE}Installing Arch Pac-Pet Tamagotchi...${NC}"
echo -e "${YELLOW}▄██████●██▄   ${CYAN}───────────────────────────────────────────${NC}"

# 1. Ставим зависимость checkupdates
echo -e "${CYAN}:: Installing pacman-contrib (for safe checkupdates)...${NC}"
sudo pacman -S --needed --noconfirm pacman-contrib

# 2. Создаём скрипт питомца в ~/.local/bin/pet
mkdir -p "$HOME/.local/bin"
cat << 'EOF' > "$HOME/.local/bin/pet"
#!/usr/bin/env python3
import os
import sys
import time
import json
import subprocess

STATE_FILE = os.path.expanduser("~/.local/share/arch_pac_pet.json")
PACMAN_LOG = "/var/log/pacman.log"

YELLOW = '\033[1;33m'
RED = '\033[1;31m'
GREEN = '\033[1;32m'
CYAN = '\033[1;36m'
GRAY = '\033[0;90m'
WHITE = '\033[1;37m'
BLACK = '\033[0;30m'
NC = '\033[0m'

CACHE_TTL = 7200
MAX_OUTDATED = 50

TEXTS = {
    "ru": {
        "fed": "покормлен | просрочка: 0 pkg | lvl:",
        "rip_top": "R.I.P. | просрочка:",
        "rip_st": "сдох (нужен pacman -Syu)",
        "rip_sub": "оживить: обновить пакеты",
        "st_ok": "сыт",
        "st_low": "голод (pacman -Syu)",
        "lang_set": "язык: RU",
        "outdated": "просрочка:"
    },
    "en": {
        "fed": "fed | outdated: 0 pkg | lvl:",
        "rip_top": "R.I.P. | outdated:",
        "rip_st": "dead (run pacman -Syu)",
        "rip_sub": "revive: upgrade packages",
        "st_ok": "fed",
        "st_low": "hungry (pacman -Syu)",
        "lang_set": "lang: EN",
        "outdated": "outdated:"
    }
}

def default_state():
    last_feed = os.path.getmtime(PACMAN_LOG) if os.path.exists(PACMAN_LOG) else time.time()
    return {
        "last_feed": last_feed,
        "last_log_mtime": last_feed,
        "eaten": 1,
        "lang": "en",
        "outdated": 0,
        "last_check": 0
    }

def load_state():
    os.makedirs(os.path.dirname(STATE_FILE), exist_ok=True)
    base = default_state()
    if os.path.exists(STATE_FILE):
        try:
            with open(STATE_FILE, "r", encoding="utf-8") as f:
                st = json.load(f)
            if isinstance(st, dict):
                for k, v in base.items():
                    st.setdefault(k, v)
                if st["lang"] not in TEXTS:
                    st["lang"] = "en"
                try:
                    st["outdated"] = max(0, int(st.get("outdated", 0)))
                except (TypeError, ValueError):
                    st["outdated"] = 0
                try:
                    st["eaten"] = max(1, int(st.get("eaten", 1)))
                except (TypeError, ValueError):
                    st["eaten"] = 1
                return st
        except Exception:
            pass
    save_state(base)
    return base

def save_state(state):
    os.makedirs(os.path.dirname(STATE_FILE), exist_ok=True)
    tmp_path = f"{STATE_FILE}.tmp.{os.getpid()}"
    with open(tmp_path, "w", encoding="utf-8") as f:
        json.dump(state, f, ensure_ascii=False, indent=2)
    os.replace(tmp_path, STATE_FILE)

def update_fields(updates):
    st = load_state()
    st.update(updates)
    save_state(st)
    return st

def refresh_cache_bg():
    code = (
        "import json, os, subprocess, time\n"
        f"path = {STATE_FILE!r}\n"
        "try:\n"
        "    out = subprocess.check_output(['checkupdates'], stderr=subprocess.DEVNULL, text=True)\n"
        "    count = len([line for line in out.splitlines() if line.strip()])\n"
        "except subprocess.CalledProcessError as e:\n"
        "    # checkupdates возвращает код 2, когда обновлений нет\n"
        "    count = 0 if e.returncode == 2 else None\n"
        "except Exception:\n"
        "    count = None\n"
        "try:\n"
        "    with open(path, 'r', encoding='utf-8') as f:\n"
        "        st = json.load(f)\n"
        "except Exception:\n"
        "    st = {}\n"
        "if count is not None:\n"
        "    st['outdated'] = max(0, int(count))\n"
        "st['last_check'] = time.time()\n"
        "tmp = f'{path}.bg.{os.getpid()}'\n"
        "with open(tmp, 'w', encoding='utf-8') as f:\n"
        "    json.dump(st, f, ensure_ascii=False, indent=2)\n"
        "os.replace(tmp, path)\n"
    )
    subprocess.Popen(
        ["python3", "-c", code],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True
    )

def apply_feed(st, log_mtime=None):
    now = time.time()
    st["last_feed"] = now
    if log_mtime is not None:
        st["last_log_mtime"] = log_mtime
    elif os.path.exists(PACMAN_LOG):
        st["last_log_mtime"] = os.path.getmtime(PACMAN_LOG)
    st["last_check"] = now
    st["outdated"] = 0
    st["eaten"] = int(st.get("eaten", 0)) + 1
    save_state(st)
    return st

st = load_state()
arg = sys.argv[1].lower() if len(sys.argv) > 1 else ""

if arg in ("help", "-h", "--help", "?"):
    print(f"\n{YELLOW}  ▄▄█████▄▄   {WHITE}PET — ARCH PACMAN TAMAGOTCHI{NC}")
    print(f"{YELLOW}▄██████●██▄   {GRAY}───────────────────────────────────────────{NC}")
    print(f"{YELLOW}████████▀     {CYAN}pet          {WHITE}— show pet / показать питомца{NC}")
    print(f"{YELLOW}██████▀       {GREEN}pet en       {WHITE}— English language / английский язык{NC}")
    print(f"{YELLOW}████████▄     {GREEN}pet ru       {WHITE}— Russian language / русский язык{NC}")
    print(f"{YELLOW}▀█████████▀   {YELLOW}pet sync     {WHITE}— refresh cache / обновить кэш пакетов{NC}")
    print(f"{YELLOW}  ▀▀█████▀▀   {GRAY}feed / кормёжка: sudo pacman -Syu{NC}\n")
    sys.exit(0)

if arg in ("en", "ru"):
    update_fields({"lang": arg})
    print(f"{GREEN}✔ {TEXTS[arg]['lang_set']}{NC}")
    sys.exit(0)

t = TEXTS[st.get("lang", "en")]

if arg == "--feed":
    st = apply_feed(st)
    print(f"{YELLOW}● {GREEN}{t['fed']} {st['eaten']}{NC}")
    sys.exit(0)

if os.path.exists(PACMAN_LOG):
    log_mtime = os.path.getmtime(PACMAN_LOG)
    prev_log_mtime = float(st.get("last_log_mtime", st.get("last_feed", 0)))
    if log_mtime > prev_log_mtime + 1e-6:
        st = apply_feed(st, log_mtime=log_mtime)

now = time.time()
sync_requested = arg in ("--sync", "sync")

if now - float(st.get("last_check", 0)) > CACHE_TTL or sync_requested:
    update_fields({"last_check": now})
    refresh_cache_bg()
    if sync_requested:
        # Небольшое ожидание, чтобы свежий кэш успел обновиться при ручном вызове
        for _ in range(20):
            time.sleep(0.25)
            cur = load_state()
            if float(cur.get("last_check", 0)) > now:
                st = cur
                break

outdated = max(0, int(st.get("outdated", 0)))

if outdated >= MAX_OUTDATED:
    print(f"\n   {RED}☠ {t['rip_top']} {outdated} pkg{NC}")
    print(f"    {GRAY}▄▄█████▄▄    {RED}{t['rip_st']}{NC}")
    print(f"  {GRAY}▄██████{RED}✖{GRAY}██▄  {WHITE}{st.get('eaten', 1)} lvl | [░░░░░░░░░░] 0%{NC}")
    print(f" {GRAY}████████▀     {GRAY}{t['rip_sub']}{NC}")
    print(f" {GRAY}██████▀       {NC}")
    print(f" {GRAY}████████▄     {NC}")
    print(f"  {GRAY}▀█████████▀  {NC}")
    print(f"    {GRAY}▀▀█████▀▀    {NC}\n")
else:
    is_hungry = outdated >= 15
    pct = max(5, int(((MAX_OUTDATED - outdated) / MAX_OUTDATED) * 100))
    bars = max(1, pct // 10)
    col = YELLOW if is_hungry else GREEN
    eye = RED if is_hungry else BLACK
    st_text = t["st_low"] if is_hungry else t["st_ok"]
    hp_bar = f"{col}{'█' * bars}{GRAY}{'░' * (10 - bars)}{NC}"

    print(f"\n   {col}📦 {t['outdated']} {outdated} pkg{NC}")
    print(f"    {YELLOW}▄▄█████▄▄    {col}{st_text}{NC}")
    print(f"  {YELLOW}▄██████{eye}●{YELLOW}██▄  {WHITE}{st.get('eaten', 1)} lvl | [{hp_bar}] {pct}%{NC}")
    print(f" {YELLOW}████████▀     {GRAY}lang: pet en / pet ru{NC}")
    print(f" {YELLOW}██████▀       {NC}")
    print(f" {YELLOW}████████▄     {NC}")
    print(f"  {YELLOW}▀█████████▀  {NC}")
    print(f"    {YELLOW}▀▀█████▀▀    {NC}\n")
EOF

chmod +x "$HOME/.local/bin/pet"
ln -sf "$HOME/.local/bin/pet" "$HOME/.local/bin/PET"

# 3. Вешаем системный хук pacman для авто-кормёжки при обновлении пакетов
echo -e "${CYAN}:: Setting up pacman hook...${NC}"
sudo mkdir -p /etc/pacman.d/hooks
TARGET_UID=$(id -u)
TARGET_USER=$(id -un)
sudo tee /etc/pacman.d/hooks/99-pac-pet.hook > /dev/null << EOF
[Trigger]
Operation = Upgrade
Type = Package
Target = *

[Action]
Description = Feeding your terminal Pac-Pet...
When = PostTransaction
Exec = /usr/bin/runuser -u ${TARGET_USER} -- env HOME=${HOME} XDG_RUNTIME_DIR=/run/user/${TARGET_UID} ${HOME}/.local/bin/pet --feed
EOF

# 4. Добавляем PATH и автозапуск в интерактивных сессиях .bashrc и .zshrc
SNIPPET_PATH='export PATH="$HOME/.local/bin:$PATH"'
SNIPPET_PET='[[ $- == *i* ]] && pet'

for RC in "$HOME/.bashrc" "$HOME/.zshrc"; do
    if [ -f "$RC" ]; then
        grep -qxF "$SNIPPET_PATH" "$RC" || echo "$SNIPPET_PATH" >> "$RC"
        # Удаляем старый безусловный 'pet', если он был добавлен ранее
        sed -i '/^pet$/d' "$RC"
        grep -qxF "$SNIPPET_PET" "$RC" || echo "$SNIPPET_PET" >> "$RC"
    fi
done

echo -e "${GREEN}✔ Installed! Type 'pet help' for commands.${NC}"
"$HOME/.local/bin/pet" sync