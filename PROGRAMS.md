# Программы и команды установки

Список всех пакетов из `pkglist.txt` (официальные репозитории Arch) и `aur_pkglist.txt` (AUR) с разбивкой по категориям и готовыми командами. Актуально на 2026-12-26.

## Быстрый старт: сухой Arch TTY → полный десктоп

1. Подключи сеть (если ещё нет): `iwctl station wlan0 connect <SSID>` (для Ethernet обычно ничего не нужно).
2. Обнови систему и поставь базу для установщика (от root или через `sudo`):

```bash
pacman -Syu --noconfirm
pacman -S --needed --noconfirm git curl sudo
```

3. Убедись, что пользователь есть в группе `wheel` и у него есть `sudo` (иначе установщик попросит пароль/права).
4. Запусти установку полного десктопа одной командой:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/Maksim426/my-dots/main/install.sh)"
```

Или из клона репозитория:

```bash
git clone https://github.com/Maksim426/my-dots.git ~/my-dots
cd ~/my-dots && ./install.sh
```

Установщик сам ставит `yay-bin`, официальные и AUR-пакеты, копирует конфиги/скрипты/обои, настраивает `/etc`, сервисы и автологин на `tty1`. После установки перезагрузи систему.

## Полезные команды

```bash
./install.sh                    # всё: пакеты + конфиги + система + обои
./install.sh --only-packages    # только пакеты
./install.sh --no-packages      # только конфиги/скрипты/система
./install.sh --no-wallpapers    # не копировать обои
./install.sh --no-system        # не трогать /etc, systemd, bluetooth, автологин
./install.sh --help
```

Если пакет из AUR не собрался, установщик продолжит и выведет список неудавшихся; повтори `yay -S <пакет>` или перезапусти `./install.sh --only-packages`.

## Программы по категориям

### 1. База, ядро и система

Базовые пакеты Arch, ядро, звук, сеть, Bluetooth, PipeWire и автологин.

Пакеты: `acpi_call`, `acpica`, `alsa-firmware`, `alsa-utils`, `base`, `base-devel`, `blueman`, `bluez`, `bluez-utils`, `efibootmgr`, `evtest`, `fwupd`, `git`, `gnome-keyring`, `grub`, `intel-ucode`, `irqbalance`, `iw`, `linux`, `linux-firmware`, `mkinitcpio`, `network-manager-applet`, `networkmanager`, `openresolv`, `os-prober`, `pacman`, `pacman-contrib`, `pipewire-alsa`, `pipewire-audio`, `pipewire-jack`, `pipewire-pulse`, `polkit-gnome`, `polkit-kde-agent`, `qt5-wayland`, `qt6-wayland`, `smartmontools`, `sof-firmware`, `sudo`, `thermald`, `timeshift`, `wireplumber`, `wpa_supplicant`, `xdg-desktop-portal-gnome`, `xdg-desktop-portal-gtk`, `xdg-desktop-portal-hyprland`, `xdg-user-dirs`, `xdg-utils`, `zram-generator`, `zsh`

Официальные репозитории:

```bash
sudo pacman -S --needed acpi_call acpica alsa-firmware alsa-utils base base-devel blueman bluez \
  bluez-utils efibootmgr evtest fwupd git gnome-keyring grub intel-ucode irqbalance iw linux \
  linux-firmware mkinitcpio network-manager-applet networkmanager openresolv os-prober pacman \
  pacman-contrib pipewire-alsa pipewire-audio pipewire-jack pipewire-pulse polkit-gnome \
  polkit-kde-agent qt5-wayland qt6-wayland smartmontools sof-firmware sudo thermald timeshift \
  wireplumber wpa_supplicant xdg-desktop-portal-gnome xdg-desktop-portal-gtk \
  xdg-desktop-portal-hyprland xdg-user-dirs xdg-utils zram-generator zsh
```

### 2. Шрифты и тема оформления

Шрифты, иконки, GTK/Qt-темы и утилиты цветовых схем.

Пакеты: `adw-gtk-theme`, `frameworkintegration`, `noto-fonts`, `noto-fonts-cjk`, `noto-fonts-emoji`, `papirus-icon-theme`, `python-materialyoucolor`, `qt6-m3shapes-git`, `ttf-dejavu`, `ttf-jetbrains-mono-nerd`, `ttf-rubik-vf`

Официальные репозитории:

```bash
sudo pacman -S --needed adw-gtk-theme frameworkintegration noto-fonts noto-fonts-cjk \
  noto-fonts-emoji papirus-icon-theme ttf-dejavu ttf-jetbrains-mono-nerd
```

AUR:

```bash
yay -S --needed python-materialyoucolor qt6-m3shapes-git ttf-rubik-vf
```

### 3. Hyprland, Caelestia и рабочий стол

Оконный менеджер, шелл, панель, порталы, файловый менеджер и виджеты.

Пакеты: `app2unit`, `ark`, `caelestia-cli`, `caelestia-shell-git`, `cage`, `cava`, `dolphin`, `dunst`, `ffmpegthumbnailer`, `gnome-software`, `grim`, `gvfs`, `gvfs-afc`, `gvfs-gphoto2`, `gvfs-mtp`, `hyprdynamicmonitors-bin`, `hyprland`, `hyprpicker`, `ibus`, `input-remapper-git`, `kdeconnect`, `libcava`, `mpvpaper`, `openrgb`, `quickshell-git`, `sddm`, `slurp`, `thunar`, `thunar-volman`, `tumbler`, `uwsm`, `wimlib`, `wofi`, `wtype`, `xdotool`, `xwayland-satellite`, `ydotool`

Официальные репозитории:

```bash
sudo pacman -S --needed ark cage cava dolphin dunst ffmpegthumbnailer gnome-software grim gvfs \
  gvfs-afc gvfs-gphoto2 gvfs-mtp hyprland hyprpicker ibus kdeconnect openrgb sddm slurp thunar \
  thunar-volman tumbler uwsm wimlib wofi wtype xdotool xwayland-satellite ydotool
```

AUR:

```bash
yay -S --needed app2unit caelestia-cli caelestia-shell-git hyprdynamicmonitors-bin \
  input-remapper-git libcava mpvpaper quickshell-git
```

### 4. Терминалы и CLI-утилиты

Терминалы, промпт, просмотр файлов, поиск, архивы и мелкие утилиты.

Пакеты: `bat`, `btop`, `cmatrix`, `direnv`, `eza`, `fastfetch`, `foot`, `github-cli`, `htop`, `jq`, `kitty`, `lazygit`, `micro`, `nano`, `ncdu`, `pv`, `rclone`, `starship`, `tailscale`, `tilda`, `trash-cli`, `ttysvr`, `unarchiver`, `unzip`, `vim`, `w3m`, `wget`, `zip`, `zoxide`

Официальные репозитории:

```bash
sudo pacman -S --needed bat btop cmatrix direnv eza fastfetch foot github-cli htop jq kitty \
  lazygit micro nano ncdu pv rclone starship tailscale tilda trash-cli ttysvr unarchiver unzip \
  vim w3m wget zip zoxide
```

### 5. Разработка и IDE

Редакторы, IDE, языки, сборка, Android SDK и отладочные инструменты.

Пакеты: `android-tools`, `android-udev`, `arduino-cli`, `arduino-ide-bin`, `ccache`, `code`, `devtools`, `eigen`, `hivex`, `jdk17-openjdk`, `jetbrains-toolbox`, `mono`, `npm`, `python-numpy`, `python-pip`, `python-pipx`, `python-pygame`, `readpe-git`, `scrcpy`, `tk`, `usbmuxd`, `vscodium-bin`, `zed`

Официальные репозитории:

```bash
sudo pacman -S --needed android-tools android-udev arduino-cli ccache code devtools eigen hivex \
  jdk17-openjdk mono npm python-numpy python-pip python-pipx python-pygame scrcpy tk usbmuxd zed
```

AUR:

```bash
yay -S --needed arduino-ide-bin jetbrains-toolbox readpe-git vscodium-bin
```

### 6. AI-инструменты

Локальный запуск моделей и CLI/IDE-ассистенты.

Пакеты: `cgpt-bin`, `claude-code`, `coder-bin`, `gemini-cli`, `hex-bin`, `kimi-code`, `ollama`, `opencode-bin`, `qwen-code-bin`

Официальные репозитории:

```bash
sudo pacman -S --needed gemini-cli ollama
```

AUR:

```bash
yay -S --needed cgpt-bin claude-code coder-bin hex-bin kimi-code opencode-bin qwen-code-bin
```

### 7. Браузеры, мультимедиа, офис и графика

Браузеры, офис, 3D-печать, CAD, графика, видео и просмотр документов.

Пакеты: `ani-cli`, `cura-bin`, `firefox`, `gimp`, `google-chrome`, `hunspell-en_us`, `hunspell-ru`, `imagemagick`, `libreoffice-fresh`, `obs-studio`, `openscad`, `pinta`, `prusa-slicer`, `webcamoid`, `zathura`, `zathura-pdf-mupdf`

Официальные репозитории:

```bash
sudo pacman -S --needed firefox gimp hunspell-en_us hunspell-ru imagemagick libreoffice-fresh \
  obs-studio openscad pinta prusa-slicer zathura zathura-pdf-mupdf
```

AUR:

```bash
yay -S --needed ani-cli cura-bin google-chrome webcamoid
```

### 8. Печать и сканирование

CUPS, сканеры и драйвер Canon Pixma.

Пакеты: `canon-pixma-gseries-tool`, `cups-pk-helper`, `sane-airscan`, `simple-scan`, `system-config-printer`

Официальные репозитории:

```bash
sudo pacman -S --needed cups-pk-helper sane-airscan simple-scan system-config-printer
```

AUR:

```bash
yay -S --needed canon-pixma-gseries-tool
```

### 9. VPN, сеть и облако

Прокси/VPN-клиенты, загрузчики и синхронизация.

Пакеты: `amneziavpn-bin`, `amneziawg-tools`, `aria2`, `happ-desktop-bin`, `v2ray`, `v2rayn-bin`

Официальные репозитории:

```bash
sudo pacman -S --needed aria2 v2ray
```

AUR:

```bash
yay -S --needed amneziavpn-bin amneziawg-tools happ-desktop-bin v2rayn-bin
```

### 10. Игры и драйверы GPU

Steam/Proton, игровые утилиты, Vulkan и драйверы Intel/AMD/Nvidia.

Пакеты: `gamemode`, `gamescope`, `intel-gpu-tools`, `intel-media-driver`, `lib32-gamemode`, `lib32-mangohud`, `libva-intel-driver`, `libva-utils`, `mangohud`, `shadps4-bin`, `steam`, `vulkan-intel`, `vulkan-nouveau`, `vulkan-radeon`, `wine`, `xf86-video-amdgpu`, `xf86-video-ati`, `xf86-video-nouveau`

Официальные репозитории:

```bash
sudo pacman -S --needed gamemode gamescope intel-gpu-tools intel-media-driver lib32-gamemode \
  lib32-mangohud libva-intel-driver libva-utils mangohud steam vulkan-intel vulkan-nouveau \
  vulkan-radeon wine xf86-video-amdgpu xf86-video-ati xf86-video-nouveau
```

AUR:

```bash
yay -S --needed shadps4-bin
```

### 11. Файловые системы и утилиты

ФС, Flatpak/Snap, магазин приложений и AUR-помощник paru.

Пакеты: `cabextract`, `dosfstools`, `exfatprogs`, `fatattr`, `flatpak`, `komi-store-bin`, `libpamac-flatpak`, `ntfs-3g`, `ntfsprogs`, `paru`, `snapd`

Официальные репозитории:

```bash
sudo pacman -S --needed cabextract dosfstools exfatprogs flatpak ntfs-3g ntfsprogs
```

AUR:

```bash
yay -S --needed fatattr komi-store-bin libpamac-flatpak paru snapd
```

## Примечания

- Команды `yay -S` требуют установленный AUR-помощник; установщик ставит `yay-bin` автоматически. Пакет `yay` намеренно не входит в списки, чтобы не конфликтовать с `yay-bin`.

- Пакеты из `pkglist.txt` можно ставить по одному: `sudo pacman -S --needed <имя>`, из `aur_pkglist.txt`: `yay -S --needed <имя>`.

- Некоторые пакеты (драйверы GPU, `linux`, `grub`, `sddm`) зависят от железа; установщик использует `--needed`, поэтому уже установленные пакеты не тронутся.

- Секреты (API-ключи, токены) в репозиторий не входят — после установки при необходимости заполни `~/.zshrc` и `~/.config/opencode/opencode.jsonc`.
