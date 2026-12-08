#!/usr/bin/env python3
"""Types keys into an interactive zsh that sources a fragment; prints the command line it runs.

    zle_type.py <fragment> <keys>    keys use Python escapes, e.g. ': abc\\x1b[1;4D\\x7f'
"""
import os
import pty
import re
import select
import shutil
import sys
import tempfile
import time


seen = b""


def read_until(fd, pattern, seconds):
    global seen
    out = b""
    end = time.time() + seconds
    while time.time() < end:
        if select.select([fd], [], [], 0.05)[0]:
            try:
                chunk = os.read(fd, 4096)
                out += chunk
                seen += chunk
            except OSError:
                break
            match = re.search(pattern, out)
            if match:
                return match
    return None


fragment, keys = sys.argv[1], sys.argv[2].encode().decode("unicode_escape").encode("latin1")
zdotdir = tempfile.mkdtemp()
with open(os.path.join(zdotdir, ".zshrc"), "w") as zshrc:
    zshrc.write(f"""PS1='> '
source '{fragment}'
preexec() {{ print -r -- "RESULT[$1]END" }}
announce-ready() {{ print -n READY }}
autoload -Uz add-zle-hook-widget
add-zle-hook-widget line-init announce-ready
""")
env = {"HOME": os.environ["HOME"], "ZDOTDIR": zdotdir, "TERM": "xterm", "PATH": os.environ["PATH"],
       "POWERLEVEL9K_DISABLE_CONFIGURATION_WIZARD": "true"}
pid, fd = pty.fork()
if pid == 0:
    os.execvpe("zsh", ["zsh", "--no-globalrcs", "-i"], env)
ready = read_until(fd, rb"READY", 10)
os.write(fd, keys + b"\r")
match = read_until(fd, rb"RESULT\[(.*?)\]END", 10)
os.write(fd, b"exit\r")
shutil.rmtree(zdotdir)
if not (ready and match):
    sys.exit(f"no command ran; terminal showed: {seen[-500:]!r}")
print(match.group(1).decode())
