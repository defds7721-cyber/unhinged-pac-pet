#!/bin/bash
set -euo pipefail

YELLOW='\033[1;33m'
RED='\033[1;31m'
GREEN='\033[1;32m'
CYAN='\033[1;36m'
WHITE='\033[1;37m'
NC='\033[0m'

echo -e "${YELLOW}  ▄▄█████▄▄   ${WHITE}Uninstalling Arch Pac-Pet Tamagotchi...${NC}"
echo -e "${YELLOW}▄██████●██▄   ${CYAN}─────────────────────────────────────────────${NC}"

# 1. Удаляем исполняемые файлы и симлинк
rm -f "$HOME/.local/bin/pet" "$HOME/.local/bin/PET"
echo -e "${GREEN}✔ Removed ~/.local/bin/pet and PET${NC}"

# 2. Удаляем pacman hook (если есть)
if [ -e "/etc/pacman.d/hooks/99-pac-pet.hook" ]; then
    echo -e "${CYAN}:: Removing /etc/pacman.d/hooks/99-pac-pet.hook...${NC}"
    sudo rm -f /etc/pacman.d/hooks/99-pac-pet.hook
    echo -e "${GREEN}✔ Removed pacman hook${NC}"
fi

# 3. Убираем строки PATH и автозапуска из .bashrc и .zshrc
SNIPPET_PATH='export PATH="$HOME/.local/bin:$PATH"'
SNIPPET_PET_NEW='[[ $- == *i* ]] && pet'

for RC in "$HOME/.bashrc" "$HOME/.zshrc"; do
    if [ -f "$RC" ]; then
        tmp_rc="${RC}.tmp.$$"
        grep -vxF "$SNIPPET_PET_NEW" "$RC" \
            | grep -vx '^pet$' \
            | grep -vxF "$SNIPPET_PATH" > "$tmp_rc"
        mv "$tmp_rc" "$RC"
        echo -e "${GREEN}✔ Cleaned $RC${NC}"
    fi
done

# 4. Спрашиваем про удаление файла состояния (уровни, язык, кэш)
STATE_FILE="$HOME/.local/share/arch_pac_pet.json"
if [ -f "$STATE_FILE" ]; then
    read -rp "Remove saved pet progress ($STATE_FILE)? [y/N]: " ans
    case "${ans,,}" in
        y|yes|д|да)
            rm -f "$STATE_FILE" "${STATE_FILE}".*
            echo -e "${GREEN}✔ Removed state file${NC}"
            ;;
        *)
            echo -e "${CYAN}:: Kept state file${NC}"
            ;;
    esac
fi

echo -e "\n${GREEN}✔ Uninstalled! Restart your shell to apply PATH/rc changes.${NC}"