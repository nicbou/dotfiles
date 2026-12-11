#!/usr/bin/env python3
from pathlib import Path
import argcomplete
import argparse
import os
import subprocess

PROJECTS_DIR = Path("~/Documents/Projects").expanduser()


def project_name_completer(prefix, **kwargs):
    return [
        entry.name
        for entry in PROJECTS_DIR.iterdir()
        if entry.is_dir() and entry.name.startswith(prefix)
    ]


parser = argparse.ArgumentParser(description="Switch between projects")

parser.add_argument(
    "project_name", help="The name of the directory containing the project"
).completer = project_name_completer

parser.add_argument(
    "subdir",
    type=Path,
    nargs="?",
    help="move into the specified subdirectory of the project",
)

parser.add_argument(
    "--claude",
    action="store_true",
    help="launch claude --dangerously-skip-permissions after switching",
)

argcomplete.autocomplete(parser)
args = parser.parse_args()

project_dir = PROJECTS_DIR / args.project_name / "source"
if not project_dir.exists():
    project_dir = project_dir.parent


assert project_dir.exists(), f"{project_dir} does not exist"
if args.subdir:
    os.chdir(project_dir / args.subdir)
else:
    os.chdir(project_dir)


# Set iTerm tab title
print(f"\033]0;{args.project_name}\007")

if (project_dir / ".git").exists():
    branch = subprocess.run(
        ["git", "branch", "--show-current"],
        cwd=project_dir,
        capture_output=True,
        text=True,
    ).stdout.strip()
    if branch:
        if branch in ("master", "main"):
            message = f"You are on branch {branch}"
        else:
            message = f"You are on branch \033[31m{branch}\033[0m"
        dirty = subprocess.run(
            ["git", "status", "--porcelain"],
            cwd=project_dir,
            capture_output=True,
            text=True,
        ).stdout.strip()
        if dirty:
            message += ", you have uncommitted changes"
        print(message)

# We can't change the cwd of the parent shell, so we start another shell in that directory
if args.claude:
    os.system('bash -l -c "claude --dangerously-skip-permissions"')
else:
    os.system("bash -l;")
