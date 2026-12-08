#!/usr/bin/env bats

setup() {
    REPO="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
}

type_in() {
    HOME="$BATS_TEST_TMPDIR" python3 -I "$REPO/tests/unit/helpers/zle_type.py" "$REPO/shell/zshrc.macos.sh" "$1"
}

binding() {
    HOME="$BATS_TEST_TMPDIR" "$(command -v zsh)" -fc "source '$REPO/shell/$1'; bindkey '$2'" | awk '{print $2}'
}

@test "macOS: Option + left / right jump word by word, like any macOS text field" {
    [ "$(binding zshrc.macos.sh '^[[1;3D')" = backward-word ]
    [ "$(binding zshrc.macos.sh '^[[1;3C')" = emacs-forward-word ]
    [ "$(binding zshrc.macos.sh '^[f')" = emacs-forward-word ]
}

@test "macOS: Option + Fn + Delete removes the next word" {
    [ "$(binding zshrc.macos.sh '^[[3;3~')" = kill-word ]
}

@test "macOS: words stop at / . - like macOS text fields" {
    HOME="$BATS_TEST_TMPDIR" run "$(command -v zsh)" -fc "source '$REPO/shell/zshrc.macos.sh'; print -r -- \"\$WORDCHARS\""
    [[ "$output" != *[/.-]* ]]
}

@test "Linux: Alt + left / right still go to line start / end" {
    [ "$(binding zshrc.linux.sh '^[[1;3D')" = beginning-of-line ]
    [ "$(binding zshrc.linux.sh '^[[1;3C')" = end-of-line ]
}

@test "the shared zshrc binds no Alt + arrows, so each OS fragment decides" {
    run grep -nE '^bindkey "\^\[\[1;3[CD]"' "$REPO/shell/.zshrc"
    [ "$status" -ne 0 ]
}

@test "macOS: Option + Left / Right stop at the start / end of each word" {
    [ "$(type_in ': abc def\x1b[1;3D\x1b[1;3DX\x1b[1;3CY')" = ": XabcY def" ]
    [ "$(type_in ': abc def\x1bb\x1bbX\x1bfY')" = ": XabcY def" ]
}

@test "macOS: Option + Delete stops at / . -" {
    [ "$(type_in ': cd foo/bar-baz\x1b\x7f')" = ": cd foo/bar-" ]
}

@test "macOS: Option + Shift + arrows select words that Delete removes" {
    [ "$(type_in ': abc def ghi\x1b[1;4D\x1b[1;4D\x7f')" = ": abc " ]
    [ "$(type_in ': abc def\x1b[1;3D\x1b[1;3D\x1b[1;4C\x7f')" = ":  def" ]
}

@test "macOS: typing replaces the selection" {
    [ "$(type_in ': abc def\x1b[1;4DXY')" = ": abc XY" ]
}

@test "macOS: moving without Shift drops the selection" {
    [ "$(type_in ': abc def\x1b[1;4D\x1b[D\x7f')" = ": ab def" ]
    [ "$(type_in ': abc\x1b[1;4D\x1b[1;4C\x7f')" = ": ab" ]
}
