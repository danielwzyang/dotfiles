# dotfiles

mainly nvim + zsh

## stuff
- `nvim/`: nvim config with lazy.nvim
- `.zshrc` / `daniel.zsh-theme`: zsh config with oh-my-zsh
- `.gdbinit` / `.clang-format` / `clangd/`: c defaults
- `vg ./prog` checks leaks
- `ghostty/`: terminal colors
- `.vimrc`: old vim config for reference
- `.gitconfig`: git aliases + defaults
- `hypr/` + `shell/` + `noctalia/`: hyprland desktop, the bar, menus, lock screen and settings are my own shell, pashell (`shell/`, quickshell). `./desktop.sh` installs it next to gnome, then `rice` updates it and `rice test` takes pictures of every menu
- `setup.sh`: rudimentary script to install zsh + omz and symlink files

## setup
```
git clone https://github.com/danielwzyang/dotfiles ~/dotfiles
cd ~/dotfiles
chmod +x setup.sh
./setup.sh
```

## note
changes starting dec 2026 were made with assistance from claude (marked `[claude]` in commits)
