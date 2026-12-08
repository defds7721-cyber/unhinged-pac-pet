# unhinged-pac-pet

a small terminal tamagotchi for arch linux.

it sits in your shell prompt and feeds on real `sudo pacman -Syu` upgrades. if you let your packages get outdated (50+ pending updates), it dies until you upgrade your system.

## install

```bash
curl -sL [https://raw.githubusercontent.com/defds7721-cyber/unhinged-pac-pet/main/install.sh](https://raw.githubusercontent.com/defds7721-cyber/unhinged-pac-pet/main/install.sh) | bash
```

## how it works

- runs `checkupdates` (from `pacman-contrib`) in the background with a 2-hour local json cache, so it won't spam arch mirrors or touch your sync db.
- uses a pacman post-transaction hook (`/etc/pacman.d/hooks/99-pac-pet.hook`) to feed the pet whenever you install or upgrade packages.

## commands

- `pet` - show pet
- `pet en` / `pet ru` - switch language
- `pet sync` - force refresh cache
- `pet help` - show commands

## uninstall

```bash
curl -sL [https://raw.githubusercontent.com/defds7721-cyber/unhinged-pac-pet/main/uninstall.sh](https://raw.githubusercontent.com/defds7721-cyber/unhinged-pac-pet/main/uninstall.sh) | bash
```

or manually:

```bash
rm -f ~/.local/bin/pet ~/.local/bin/PET ~/.local/share/arch_pac_pet.json && sudo rm -f /etc/pacman.d/hooks/99-pac-pet.hook && sed -i '/^pet$/d;/\[\[\$- == \*i\*\]\] && pet/d' ~/.bashrc ~/.zshrc 2>/dev/null || true
```