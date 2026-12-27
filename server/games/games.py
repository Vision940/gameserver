import os
import tarfile
import tempfile

from importlib import import_module

from flask import (
    abort,
    after_this_request,
    Blueprint,
    render_template,
    Response,
    send_file
)
from jinja2 import TemplateNotFound

from server.games.base import Game
from server.api.api import Api


## Globals ##
GAME_LIST = [Game(game) for game in os.listdir('static/games') if os.path.isfile(f'static/games/{game}/{game}')]
GAME_CMDS = [game.cmd_name for game in GAME_LIST]
GAME_DICT = {game.cmd_name: game for game in GAME_LIST}
GAME_SOURCES = [game.source_name for game in GAME_LIST]
GAME_SHORT_NAMES = [(game.short_name, game.cmd_name) for game in GAME_LIST if game.short_name != game.cmd_name]
GAME_ALL_NAMES = [name for game in GAME_LIST for name in (game.source_name, game.short_name, game.cmd_name)]

bp = Blueprint("games", __name__, url_prefix="/games")


## Initializer ##
def import_game_bps(app):
    """
    Function to dynamically import game route blueprints
    Called from main app on startup
    """

    for game_dir in os.listdir('static/games'):
        bp_dir = f'static/games/{game_dir}/server'

        if not os.path.isdir(bp_dir):
            continue

        filename = f"{bp_dir}/{game_dir}.py"
        if os.path.isfile(filename):
            module_name = f'{filename.replace("/", ".")[:-3]}'
            module = import_module(module_name)

            # Find blueprint object within module and add
            for attr_name in dir(module):
                attr = getattr(module, attr_name)
                if isinstance(attr, Api):
                    attr.register_api(app)
                elif isinstance(attr, Blueprint):
                    app.register_blueprint(attr)


## Routes ##
@bp.route('/')
def games():
    try:
        script = render_template(
            "client/games",
            game_list=GAME_LIST,
            game_cmds=GAME_CMDS,
            short_name_list=GAME_SHORT_NAMES
        )
    except TemplateNotFound:
        abort(404)

    return Response(script, mimetype="text/plain")


@bp.route('/<name>')
def game_name(name):
    if name not in GAME_SOURCES:
        abort(404)

    game_obj = Game(name)
    try:
        script = render_template(
            "engine/game-base",
            game = game_obj
        )
    except TemplateNotFound:
        abort(404)

    return Response(script, mimetype="text/plain")


@bp.route('/<name>-utils')
def game_utils(name):
    if name not in GAME_SOURCES:
        abort(404)

    game_obj = Game(name)
    try:
        script = render_template(
            "engine/game-utils",
            game = game_obj
        )
    except TemplateNotFound:
        abort(404)

    return Response(script, mimetype="text/plain")


@bp.route('/<name>-common')
def game_common(name):
    if name not in GAME_SOURCES:
        abort(404)

    game_obj = Game(name)
    try:
        script = render_template(
            "engine/game-common",
            game = game_obj
        )
    except TemplateNotFound:
        abort(404)

    return Response(script, mimetype="text/plain")


@bp.route("/<name>-assets.tar.gz")
def get_assets(name):
    # Check that assets dir exists
    asset_dir=f'static/games/{name}/assets'
    if not os.path.isdir(asset_dir):
        abort(404, "Directory not found")

    # Get tmp path for asset .tar.gz
    fd, tmp_path = tempfile.mkstemp(suffix=".tar.gz")
    os.close(fd)

    # gzip assets
    with tarfile.open(tmp_path, "w:gz") as tar:
        tar.add(asset_dir, arcname=".")

    # Set up cleanup
    @after_this_request
    def cleanup(response):
        os.remove(tmp_path)
        return response

    # Send out gzipped assets
    return send_file(
        tmp_path,
        as_attachment=True,
        download_name=f"{name}-assets.tar.gz",
        mimetype="application/gzip",
    )

@bp.route('/<name>-demo')
def game_demo(name):
    if name not in GAME_SOURCES:
        abort(404)

    # Concatenate all demo templates to one file
    prefix = "engine/game-demo"
    demo_files = [
        "game-demo",
        "scenes/controls",
        "scenes/intro",
        "scenes/pause",
        "scenes/title"
    ]
    game_obj = Game(name)
    script=""
    for file in demo_files:
        try:
            script += render_template(
                f"{prefix}/{file}",
                game = game_obj
            )
        except TemplateNotFound:
            abort(404)

    return Response(script, mimetype="text/plain")

