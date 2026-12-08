#!/bin/bash
set -e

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
import os, sys, time, json, subprocess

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

def load_state():
    os.makedirs(os.path.dirname(STATE_FILE), exist_ok=True)
    if os.path.exists(STATE_FILE):
        try:
            with open(STATE_FILE, "r") as f:
                st = json.load(f)
                st.setdefault("lang", "en")
                st.setdefault("outdated", 0)
                st.setdefault("last_check", 0)
                st.setdefault("eaten", 1)
                st.setdefault("last_feed", time.time())
                return st
        except Exception:
            pass
    last_feed = os.path.getmtime(PACMAN_LOG) if os.path.exists(PACMAN_LOG) else time.time()
    state = {"last_feed": last_feed, "eaten": 1, "lang": "en", "outdated": 0, "last_check": 0}
    save_state(state)
    return state

def save_state(state):
    with open(STATE_FILE, "w") as f:
        json.dump(state, f)

def refresh_cache_bg():
    cmd = (
        f"OUT=$(checkupdates 2>/dev/null | wc -l); "
        f"python3 -c 'import json,time; p=\"{STATE_FILE}\"; "
        f"d=json.load(open(p)); d[\"outdated\"]='\"$OUT\"'; d[\"last_check\"]=time.time(); "
        f"json.dump(d, open(p,\"w\"))'"
    )
    subprocess.Popen(["bash", "-c", cmd], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)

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
    st["lang"] = arg
    save_state(st)
    print(f"{GREEN}✔ {TEXTS[arg]['lang_set']}{NC}")
    sys.exit(0)

t = TEXTS[st.get("lang", "en")]

if arg == "--feed":
    st["last_feed"] = time.time()
    st["last_check"] = time.time()
    st["outdated"] = 0
    st["eaten"] = st.get("eaten", 0) + 1
    save_state(st)
    print(f"{YELLOW}● {GREEN}{t['fed']} {st['eaten']}{NC}")
    sys.exit(0)

if os.path.exists(PACMAN_LOG):
    log_mtime = os.path.getmtime(PACMAN_LOG)
    if log_mtime > st["last_feed"]:
        st["last_feed"] = log_mtime
        st["outdated"] = 0
        st["last_check"] = time.time()
        st["eaten"] = st.get("eaten", 0) + 1
        save_state(st)

now = time.time()

if now - st.get("last_check", 0) > CACHE_TTL or arg in ("--sync", "sync"):
    st["last_check"] = now
    save_state(st)
    refresh_cache_bg()

outdated = int(st.get("outdated", 0))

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

# 3. Вешаем системный хук pacman для авто-кормёжки
echo -e "${CYAN}:: Setting up pacman hook...${NC}"
sudo mkdir -p /etc/pacman.d/hooks
CURRENT_USER=$(whoami)
USER_HOME="$HOME"
sudo bash -c "cat << EOF > /etc/pacman.d/hooks/99-pac-pet.hook
[Trigger]
Operation = Install
Operation = Upgrade
Type = Package
Target = *

[Action]
Description = Feeding your terminal Pac-Pet...
When = PostTransaction
Exec = /usr/bin/su - $CURRENT_USER -c '$USER_HOME/.local/bin/pet --feed'
EOF"

# 4. Добавляем PATH и автозапуск в .bashrc и .zshrc (если установлен zsh)
for RC in "$HOME/.bashrc" "$HOME/.zshrc"; do
    if [ -f "$RC" ]; then
        grep -qxF 'export PATH="$HOME/.local/bin:$PATH"' "$RC" || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$RC"
        grep -qxF 'pet' "$RC" || echo 'pet' >> "$RC"
    fi
done

echo -e "${GREEN}✔ Installed! Type 'pet help' for commands.${NC}"
"$HOME/.local/bin/pet" sync
sleep 1
"$HOME/.local/bin/pet"
