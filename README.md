# unhinged-pac-pet

terminal tamagotchi for arch linux. feeds on `sudo pacman -Syu`. dies at 50+ outdated packages until upgraded.
терминальный тамагочи для arch linux. кормится через `sudo pacman -Syu`. дохнет при 50+ устаревших пакетах до обновления.

## install / установка

```bash
curl -sL [https://raw.githubusercontent.com/defds7721-cyber/unhinged-pac-pet/main/install.sh](https://raw.githubusercontent.com/defds7721-cyber/unhinged-pac-pet/main/install.sh) | bash

how it works / как работает
 * background checkupdates (pacman-contrib) with a 2-hour cache (~/.local/share/arch_pac_pet.json).
 * фоновый checkupdates (pacman-contrib) с кэшем на 2 часа (~/.local/share/arch_pac_pet.json).
 * pacman hook (/etc/pacman.d/hooks/99-pac-pet.hook) feeds and levels up the pet on upgrades.
 * хук pacman (/etc/pacman.d/hooks/99-pac-pet.hook) кормит и повышает уровень при обновлении пакетов.
 * runs in interactive shells only ([[ $- == *i* ]] && pet) in .bashrc / .zshrc.
 * запускается только в интерактивных шеллах ([[ $- == *i* ]] && pet) в .bashrc / .zshrc.
commands / команды
 * pet — show pet / показать питомца
 * pet en / pet ru — language / язык
 * pet sync — force cache refresh / обновить кэш
 * pet help — help / справка
uninstall / удаление
curl -sL [https://raw.githubusercontent.com/defds7721-cyber/unhinged-pac-pet/main/uninstall.sh](https://raw.githubusercontent.com/defds7721-cyber/unhinged-pac-pet/main/uninstall.sh) | bash