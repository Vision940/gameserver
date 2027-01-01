# Game Server / Vision Engine Overview

The Vision Engine is a extensible bash game engine architecture. It provides the skeleton of a terminal-based game. The engine is served out by the Game Server project, which provides a postgres database, unified server API, and flask server backend.

Given these tools, clients are able to source bash scripts served by the server that dynamically load the engine and interact with the server. Games are free to use any part of the engine they desire. The ultimate design goal is that creating a functional game is as simple as `mkdir GAME` in `static/games`.

## Server Terms

- **Game:** Submodule shipped with the gameserver release. A game can import any bash code from the server's static/ path, as well as utilize the bash client/engine templates rendered by the server. Games are able to be submodules because they come bundled with all functionality they need to bring. Games can include their own database migrations, server code, assets, and man pages that the server knows how to parse and serve. This design flow is implemented so that an update to a game is just one commit on the main gameserver repository, and games can be pulled in / maintained by any contributor that decides to write one.

## Engine Terms

These terms are used in the engine infrastructure and design.

- **Scene:** Games are made up of scenes. Scenes are comprised of individual nodes that the scene controls in the render loop. A scene can subscribe to keyboard/mouse events and provide handlers to change node state on input. Scenes are pushed and popped from a stack. For example, when a user pauses a game with `Esc` in the demo game, the pause scene is pushed, with the default frame set to the current frame with the pause box drawn on top. The button nodes are then rendered every frame, and input is handled/managed by the scene's subscribed handlers. If a user resumes, the scene gets popped, and the game is back in the state it was before the pause scene was pushed.
- **Node:** Nodes describe individual elements rendered onto a scene. Nodes are created with a position and sprite, and should be managed at the scene layer.
- **Widget:** A widget is a specifically implemented type of node within the engine. These provide singular, reusable implementation and management of common node types such as buttons or menus.
- **Sprite:** A sprite is a combination of ascii and terminal characters that, when printed to the terminal screen, creates an image. Sprites are generated on release and cached client-side at runtime. Sprites can either be static, raw files or animations containing multiple static, raw frames and definitions for their behavior. See [sprites](sprites.md) for more implementation information.
- **Frame:** The frame is what is drawn to the screen on every render invocation. A frame is represented in the engine by a single indexed array the size of the terminal screen that contains "cells" representing each terminal character. The rendering engine prints the current frame once per invocation, as long as it is within the maximum frames per second specified.

## Mental Model

A good mental flow to understand the engine is this:

- A game is made up of scenes that interact with events.
- A scene is made up of nodes that interact with sprites and text on the frame.
- The node is subject to events subscribed to by the scene, which changes its animation/behavior state.
- The scene changes node states based on subscribed events, so nodes are dumb and sprites are dumber.
- A node can make handling itself easier by providing managing helpers to the scene.
- Nodes extended this way are referred to as widgets.

Nodes interact with the frame, drawing themselves where they know their location to be.

Sprite handling in the engine tracks node animation states, and caches possible frame data to print.

When a node needs to print, this is roughly what happens:

- Node needs to be printed to screen
- Node knows position and sprite ID
- Node asks `__gs_sprite` for current raw sprite ID to draw
- `__gs_sprite` says okay, draw this next
- Node says okay, draws into frame cells

This way, the sprite function acts as more of an art manager and all functional node interaction with the screen/game is controlled in the node itself.

## Conventions

All games using the Vision Engine are expected to have a title screen and pause menu. These can be customized from the defaults, but they are expected to exist. This aims to provide familiarity to users and create a unified feel throughout the server's games.

All games using the Vision Engine are also expected to use the latest intro version available at development start. This aims to give users a visual indication of what to expect from a game as the engine progresses. It will also be a cool way to show passage of time. Ideally the engine intro gets more complex/cool as it gets iterated upon, à la UFO 50.

Fatal errors are reserved for client/game runtime startup. Most Vision Engine game errors are fatal in general, but the fatal option to `__gs_errormsg` is only really used in startup error messages.

Sprite source `.txt` files are generally expected to have an even number of lines (unless an odd number is absolutely necessary). See the note at line 40 of `dev/lib/sprite-to-bmp` for more information.

## Style Guide

These are the arbitrary rules with which the server was developed. It doesn't mean all the server code follows them, as developer taste and knowledge has changed throughout engine dev.

On a more personal note, I am sorry for some of these. I just like it like this.

- Associative array indexing should be quoted to emphasize the nature of the array.
- Filenames in logs should be printed with ${file@Q} syntax.
- If statements with a single condition and logic branch should use the `x && {` syntax instead of `if x; then`. Prefer `[[ y =~ z ]] || {` over `[[ ! y =~ z ]] && {`.
- Functions calling themselves should use `$FUNCNAME`.
- Prefer setting variables to `true` or `false` and running `$var &&` over setting to a string and testing `[[ -n "$var" ]]`.
- Explicit `return 0` if last command in function could return non-zero.
- Comments should start with a capital letter unless inline.
- Functions snake case, globals screaming snake case, local vars camel case (or just all lower).

More basic/typical bash style below.

- Only fork to external commands if absolutely necessary.
- Two space tabs with `expandtab` unless editing `lib/` code with a different convention or doing a heredoc.
- Quote strings, even if unnecessary. It's idiomatic.
- Use "math time" for comparison. NEVER `-gt` or anything like it.
- Always double bracket `test` syntax, also idiomatic.

