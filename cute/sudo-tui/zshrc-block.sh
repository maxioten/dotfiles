# sudo password: the dragon pop-up (falls back to the terminal TUI on a tty / ssh)
export SUDO_ASKPASS="$HOME/.local/bin/sudo-askpass"
sudo() {
    local has_askpass=0 has_nonint=0 arg
    for arg in "$@"; do
        case "$arg" in
            -A|--askpass) has_askpass=1 ;;
            -n|--non-interactive) has_nonint=1 ;;
        esac
    done
    if [[ "$has_askpass" -eq 0 && "$has_nonint" -eq 0 && -t 1 && -x "${SUDO_ASKPASS:-}" ]]; then
        command sudo -A "$@"
    else
        command sudo "$@"
    fi
}
