# Your functions, shared by bash and zsh. Keep them POSIX-compatible, or move shell-specific
# ones into ~/.bashrc / ~/.zshrc. gityourshtuff's own (use_shtuff) load before this file.
mkcd() { mkdir -p -- "$1" && cd -- "$1"; }
