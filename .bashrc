# ~/.bashrc -- managed by GitYourShtuff
# shtuff is not loaded here: each dot-* command loads it itself. Run `use_shtuff` to load it
# into this shell on demand.

# System-wide settings first. Fedora, RHEL and macOS keep them in /etc/bashrc, which bash
# doesn't read by itself: without this, terminal windows (non-login shells) start with a bare
# `bash-5.2$` prompt, no tab completion and none of /etc/profile.d. Debian, Ubuntu and Arch
# use /etc/bash.bashrc, which bash already reads, so this is a no-op there.
[ -r /etc/bashrc ] && . /etc/bashrc

for f in env aliases functions; do
    [ -r "$HOME/.config/shell/$f.sh" ] && . "$HOME/.config/shell/$f.sh"
done
unset f
