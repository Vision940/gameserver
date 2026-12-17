#!/usr/bin/env python3

import os
import shutil
import subprocess
import sys

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CFG_TEMPLATE = ROOT / "release/config.json-template"
DEV_CONFIG = ROOT / "data/dev-config.json"
GAMES_DIR = ROOT / "static/games"

# Work either as `python3 -m scripts.dev-install` or `python3 scripts/dev-install.py`
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from server.funcs import json  # load_json/save_json helpers


def dev_install():
    if not os.path.isfile(CFG_TEMPLATE):
        print(f"ERROR: Config template not found: {CFG_TEMPLATE}", file=sys.stderr)
        print("       Ensure running install from top level", file=sys.stderr)
        return 1

    os.makedirs(os.path.dirname(DEV_CONFIG), exist_ok=True)

    if not os.path.isfile(DEV_CONFIG):
        shutil.copyfile(CFG_TEMPLATE, DEV_CONFIG)
        print(f"INFO: Created {DEV_CONFIG} from {CFG_TEMPLATE}")

    user = os.getlogin()
    if not user:
        print("ERROR: Could not determine current user to add to admins", file=sys.stderr)
        return 1

    config = json.load_json(DEV_CONFIG)
    admins = config.get("admins")
    if user not in admins:
        admins.append(user)
        json.save_json(DEV_CONFIG, config)
        print(f"INFO: Added {user!r} to dev admin list")
    else:
        print(f"INFO: {user!r} already in dev admin list")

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

    if dev_install() != 0:
        return 1

    if install_games() != 0:
        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(install())

