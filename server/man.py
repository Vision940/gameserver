import os
import html
import subprocess

from pathlib import Path

import markdown

from flask import (
    abort,
    Blueprint,
    render_template,
    request,
    Response,
    url_for
)
from jinja2 import Environment, FileSystemLoader

from server import __version__ as SERVER_VER
from server.games.games import GAME_LIST, GAME_DICT, GAME_CMDS, GAME_SHORT_NAMES

ROOT = Path(__file__).resolve().parents[1]
MAN_DIR = ROOT / "man"
DEFAULT_GAME_MAN = MAN_DIR / "<game>.1"

bp = Blueprint("man", __name__, url_prefix="/man", template_folder="../man")


@bp.route("/")
def man_index():
    return render_template("man_index.html", groups=discover_docs())


@bp.route("/<name>", defaults={"scope": None})
@bp.route("/<scope>/<name>")
def doc_page(name, scope):
    raw = name.endswith(".1")

    if name.endswith((".1", ".md")):
        filename = name
    else:
        filename = f"{name}.1"

    path = find_doc(filename, scope)
    if path.suffix == ".md":
        rendered = render_markdown(path)
    else:
        game = None
        if path == DEFAULT_GAME_MAN:
            game = GAME_DICT.get(Path(filename).stem)
        roff = render_doc_template(path, html=not raw, game=game)

        if raw: return Response(roff, mimetype="text/plain")
        rendered = render_man_html(roff)

    return render_template("man_page.html", name=Path(filename).stem, rendered=rendered)


def doc_sources():
    yield "server", "Game Server", MAN_DIR

    for game in GAME_LIST:
        yield (
            game.source_name,
            game.full_name or game.cmd_name,
            ROOT / "static" / "games" / game.source_name / "man"
        )

    yield "dev", "Development", ROOT / "dev" / "man"


def discover_docs():
    groups = {}

    for scope, title, directory in doc_sources():
        if not directory.is_dir(): continue

        pages = sorted(
            path for path in directory.iterdir()
            if path.is_file() and path.suffix in (".1", ".md")
        )

        if pages:
            groups[scope] = {
                "title": title,
                "pages": {page.name: page for page in pages}
            }

    return groups


def find_doc(filename, scope=None):
    groups = discover_docs()

    if scope is not None:
        page = groups.get(scope, {}).get("pages", {}).get(filename)
        if page is not None: return page
    else:
        matches = [
            group["pages"][filename]
            for group in groups.values()
            if filename in group["pages"]
        ]

        if len(matches) > 1:
            abort(409, "Ambiguous document name")

        if matches: return matches[0]

    # Fall back to the <game>.1 man page
    if filename.endswith(".1"):
        game = GAME_DICT.get(Path(filename).stem)

        if game and scope in (None, "server", game.source_name):
            # Show games without custom man page in server scope
            if scope == "server" and any(
                filename in group["pages"]
                for group in groups.values()
            ):
                abort(404)

            if DEFAULT_GAME_MAN.is_file():
                return DEFAULT_GAME_MAN

    abort(404)


def get_doc_game(path):
    for game in GAME_LIST:
        directory = ROOT / "static" / "games" / game.source_name / "man"
        if path.parent == directory:
            return game
    return None


def render_markdown(path):
    content = render_doc_template(path, html=True)
    return markdown.markdown(
        content,
        extensions=["fenced_code", "tables", "toc"]
    )


def render_doc_template(path, html=False, game=None):
    def man_ref(name, scope=None, punctuation=""):
        if not html:
            return f".BR {name} {punctuation}"

        link = url_for(
            "man.doc_page",
            name=name,
            scope=scope,
            _external=True
        )

        return (
            f".UR {link}\n"
            f".BR {name}\n"
            f".UE {punctuation}"
        )

    env = Environment(
        loader=FileSystemLoader(path.parent),
        autoescape=False
    )

    game = game or get_doc_game(path)
    return env.get_template(path.name).render(
        url=request.host_url.rstrip("/"),
        version=game.version if game else SERVER_VER,
        game=game,
        game_list=f"\n{', '.join(GAME_CMDS)}",
        short_name_list=GAME_SHORT_NAMES,
        man_ref=man_ref,
        html=html
    )


def render_man_html(roff):
    result = subprocess.run(
        ["groff", "-Thtml", "-man"], input=roff, text=True,
        capture_output=True, check=True
    )

    return result.stdout

