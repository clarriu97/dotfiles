# zshrc.macos.sh — macOS-specific fragment (sourced from ~/.zshrc).

# --- Homebrew on PATH (Apple Silicon in /opt/homebrew, Intel in /usr/local) -
if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
fi
BREW_PREFIX="${HOMEBREW_PREFIX:-/opt/homebrew}"

# --- VS Code `code` command ------------------------------------------------
# On macOS the 'code' binary lives inside the app bundle, not on PATH (unlike
# Linux, where the package already drops it in /usr/bin). Add it if the app
# exists, so `code .` works from the terminal.
VSCODE_BIN="/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
[[ -d "$VSCODE_BIN" ]] && export PATH="$PATH:$VSCODE_BIN"

# --- Text editing like any macOS text field -------------------------------
# Option + Left/Right jump to the start / end of words, Option + Shift + Left/Right select them,
# typing or Delete replaces the selection, Option + Fn + Delete deletes the
# next word, and words stop at / . -
# Defined before the plugins below so they wrap these widgets too.
select-word() {
    (( REGION_ACTIVE )) || zle set-mark-command
    zle ${WIDGET#select-}
}
replace-selection() {
    if (( REGION_ACTIVE && MARK != CURSOR )); then
        zle kill-region
        [[ $WIDGET == backward-delete-char ]] && return
    fi
    zle .$WIDGET
}
deselect-unless-selecting() {
    [[ $LASTWIDGET == select-*-word ]] || REGION_ACTIVE=0
}
zle -N select-backward-word select-word
zle -N select-emacs-forward-word select-word
zle -N self-insert replace-selection
zle -N backward-delete-char replace-selection
autoload -Uz add-zle-hook-widget
add-zle-hook-widget line-pre-redraw deselect-unless-selecting
bindkey "^[[1;3D" backward-word
bindkey "^[[1;3C" emacs-forward-word
bindkey "^[f" emacs-forward-word
bindkey "^[[1;4D" select-backward-word
bindkey "^[[1;4C" select-emacs-forward-word
bindkey "^[[3;3~" kill-word
WORDCHARS="${WORDCHARS//[\/.-]/}"

# --- Autosuggestions, syntax highlighting and Powerlevel10k ----------------
# Warp ships these out of the box, so they are only loaded outside Warp
# (e.g. the VS Code integrated terminal).
if [[ "$TERM_PROGRAM" != "WarpTerminal" && -t 0 ]]; then
    [[ -r "$BREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] && \
        source "$BREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
    [[ -r "$BREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] && \
        source "$BREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
    [[ -r "$BREW_PREFIX/share/powerlevel10k/powerlevel10k.zsh-theme" ]] && \
        source "$BREW_PREFIX/share/powerlevel10k/powerlevel10k.zsh-theme"
fi

# --- macOS-specific aliases ------------------------------------------------
alias spo="sudo shutdown -h now"
alias srb="sudo shutdown -r now"
alias update="brew update && brew upgrade && brew cleanup"
# Clipboard: pbcopy/pbpaste are native. Linux-style shortcuts:
alias setclip="pbcopy"
alias getclip="pbpaste"

# --- macOS-specific functions ----------------------------------------------
# 'open' is already native on macOS, no need to redefine it.
function ss() { screencapture -ic; }                     # interactive screenshot to the clipboard
