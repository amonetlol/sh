#!/usr/bin/env python3
"""Manage per-pane SSH status and dispatch the tmux status bar buttons."""

import json
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parent
STYLES = re.compile(r"(#\[fg=#(?:e78284|e5c890|a6d189|a5adce)\])")
ANSI = re.compile(r"\x1b\[[0-?]*[ -/]*[@-~]|[\x00-\x1f\x7f-\x9f]")
LAYOUTS = {"Horizontal": "h", "Vertical": "v", "Metade": "=", "Tiling": "T", "Multi": "m"}


def tmux(*args):
    return subprocess.run(
        ["tmux", "-L", "tmx", *args], text=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL
    ).stdout.rstrip("\n")


def capture(args, script=None, timeout=3):
    try:
        return subprocess.run(
            args, input=script, text=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
            timeout=timeout, errors="replace",
        ).stdout
    except (OSError, subprocess.TimeoutExpired):
        return ""


def display_text(text, styles=False):
    text = ANSI.sub("", text)
    if not styles:
        return text.replace("#", "##")
    return "".join(
        part if STYLES.fullmatch(part) else part.replace("#", "##")
        for part in STYLES.split(text)
    )


def click(action, client, window):
    keys = {"z": "z", "h": "h", "v": "v", "eq": "=", "t": "t", "T": "T", "m": "m",
            "plus": "+", "minus": "-", "wplus": "W", "wminus": "X", "help": "?", "suspend": "d", "close": "q"}
    if action == "binds":
        tmux("display-popup", "-c", client, "-E", "-w", "85%", "-h", "80%", "-T",
             " tmux · binds padrão ", "tmux list-keys -N | less -~")
        return
    if action == "swp":
        current = tmux("display-message", "-p", "-t", window, "#{@mode}")
        modes = list(LAYOUTS)
        index = modes.index(current) if current in LAYOUTS else -1
        key = LAYOUTS[modes[(index + 1) % len(modes)]]
    else:
        key = keys.get(action)
    if key:
        tmux("switch-client", "-c", client, "-T", "prefix")
        tmux("send-keys", "-c", client, "-K", key)


def ssh_settings(ssh, args):
    # Administrative and forwarding-only invocations keep the original SSH behavior.
    if any(arg.startswith(("-G", "-O", "-Q", "-V", "-W", "-f", "-M")) for arg in args):
        return {}
    output = capture([ssh, "-G", *args])
    settings = dict(line.split(" ", 1) for line in output.splitlines() if " " in line)
    if settings.get("sessiontype") == "none" or settings.get("requesttty") in {"false", "no"}:
        return {}
    return settings


def foreground(pid):
    if sys.platform.startswith("linux"):
        try:
            fields = Path(f"/proc/{int(pid)}/stat").read_text().rsplit(")", 1)[1].split()
            return fields[2] == fields[5]  # Process group and foreground terminal group.
        except (OSError, ValueError, IndexError):
            return False
    groups = capture(["ps", "-p", str(pid), "-o", "pgid=", "-o", "tpgid="]).split()
    return len(groups) == 2 and groups[0] == groups[1]


def ssh_session(args):
    ssh = os.environ.get("TMX_REAL_SSH", "/usr/bin/ssh")
    pane = os.environ.get("TMUX_PANE")
    settings = ssh_settings(ssh, args) if pane and sys.stdin.isatty() and sys.stdout.isatty() else {}
    host = settings.get("host")
    if not host:
        os.execv(ssh, [ssh, *args])

    with TemporaryDirectory(prefix="tmx-ssh-", dir="/tmp") as directory:
        control = settings.get("controlpath")
        options = []
        if control is None and settings.get("controlmaster", "false") == "false":
            control = f"{directory}/mux"
            options = ["-o", "ControlMaster=auto", "-o", "ControlPersist=no", "-S", control]
        elif control:
            if control == "none" or "%" in control:
                control = None
            else:
                control = str(Path(control).expanduser().absolute())

        metadata = json.dumps([os.getpid(), host, control])
        tmux("set-option", "-p", "-t", pane, "@tmx_ssh", metadata)
        tmux("set-option", "-p", "-t", pane, "@tmx_ssh_host", display_text(host))
        try:
            return subprocess.call([ssh, *options, *args])
        except KeyboardInterrupt:
            return 130
        finally:
            if tmux("display-message", "-p", "-t", pane, "#{@tmx_ssh}") == metadata:
                for name in ("@tmx_ssh", "@tmx_ssh_host"):
                    tmux("set-option", "-p", "-u", "-t", pane, name)


def status(pane):
    script = (ROOT / "metrics.sh").read_text()
    label = "Local"
    host = ""
    metadata = tmux("display-message", "-p", "-t", pane, "#{@tmx_ssh}")
    if metadata:
        pid, host, control = json.loads(metadata)
    if metadata and foreground(pid):
        label = "SSH"
        # An absent or stale socket must never initiate a second login.
        output = capture([
            os.environ.get("TMX_REAL_SSH", "/usr/bin/ssh"), "-F", "/dev/null", "-T", "-S", control,
            "-o", "BatchMode=yes", "-o", "ProxyCommand=/bin/false", "--", "localhost", "sh -s",
        ], script) if control and Path(control).is_socket() else ""
    else:
        host = ""
        output = capture(["sh", "-s"], script)
    fields = next((line.split("\t", 2) for line in output.splitlines()
                   if line.startswith("tmx-status\t")), [])
    if len(fields) == 3:
        _, host, metrics = fields
    else:
        metrics = "métricas indisponíveis"
    print(f"#[fg=#8caaee,bold]{label} {display_text(host)}#[fg=#a5adce,nobold] {display_text(metrics, styles=True)}")


if __name__ == "__main__":
    if Path(sys.argv[0]).name == "ssh":
        raise SystemExit(ssh_session(sys.argv[1:]))
    if sys.argv[1] == "status":
        status(sys.argv[2])
    elif sys.argv[1] == "click" and len(sys.argv) == 5:
        click(*sys.argv[2:])
