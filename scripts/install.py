#!/usr/bin/env python3

import os
import subprocess
import sys

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = ROOT / "data/config.json"
GAMES_DIR = ROOT / "static/games"

# Work either as `python3 -m scripts.dev-install` or `python3 scripts/dev-install.py`
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from server.funcs import json


def install_admin():
    config = json.load_json(str(CONFIG))
    admins = config.setdefault("admins", [])

    if not isinstance(admins, list):
        print("ERROR: Invalid admin list", file=sys.stderr)
        return 1

    if admins:
        print("INFO: Admin list already populated")
        return 0

    print("INFO: No Gameserver administrators configured")

    try:
        while True:
            user = input("Enter initial admin username: ").strip()

            if user and not any(char.isspace() for char in user):
                break

            print("ERROR: Username cannot be empty")
    except (EOFError, KeyboardInterrupt):
        print("\nERROR: Admin setup cancelled", file=sys.stderr)
        return 1

    admins.append(user)
    json.save_json(str(CONFIG), config)
    print(f"INFO: Added {user!r} to admin list")

    return 0


def install_games():
    for script in sorted(GAMES_DIR.glob("**/release/install.sh")):
        game_dir = script.parent.parent

        print(f"INFO: Installing {game_dir.name}", flush=True)

        try:
            subprocess.run(["bash", str(script)], cwd=game_dir, check=True)
        except (subprocess.CalledProcessError, OSError) as error:
            print(f"ERROR: Failed to install {game_dir.name}: {error}", file=sys.stderr)
            return 1

    return 0


def install():
    os.chdir(ROOT)

    if install_admin() != 0:
        return 1

    if install_games() != 0:
        return 1

    print("INFO: Gameserver installation complete")
    return 0


if __name__ == "__main__":
    raise SystemExit(install())

