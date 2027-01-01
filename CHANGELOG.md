# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/2.0.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Controls scene template called from pause menu button.
- Unbinding keybinds is possible, optionally specifying event to unbind.
- Textbox widget made stable and implemented, though still early. Text is printable without scrolling, but with scrollbar!
- Four separate methods of tracking time across game runtimes.
- Performance tracking, including timer support and fps / average fps implementations.
- Games will now automatically pause when focus is lost by default.
- Games can change pointer type and terminal title during runtime (where supported).
- Button widgets now show "pointer" pointer on hover where supported (kitty, ghostty, etc).
- Explicit, though discouraged, support for sprites with odd number of lines in source text file. This was already possible, but would have subtly messed up the frame in the blit process.

### Changed

- Keyboard bindings can optionally fail if overwrite would occur.
- Popup menu is no longer entangled with scene-specific baseframe handling. The reduction in speed of drawing the menu every frame is negligible given the speed boost the new-ish builtins provide. This fits the design philosophy of the engine way better in general, anyway.
- Convention for a scene referencing itself in a scene function simplified by specifying a scene variable at the top of the function.
- Dependency on sort removed in builtin loading to avoid sort implementation compatibility issues.
- Render intervals to no longer be controlled by main game loop.
- Demo intro scene to control frame timing.
- Mouse SGR sequence support is now much more in depth.
- Frame draws send as "synchronized updates" with bsu/esu. This removes a lot of tearing that was present but taken for granted before.

### Fixed

- Detection of musl builtin compatibility on void linux.
- Compatibility with busybox command implementations.
- Event recursion actually works now. Any event was evaluating as active in the past... whoops.
- Esc input during mouse input sequences will no longer break anything or act weird. This is due to a whole-engine rewrite of the keyboard input module that got way too technical... in a good way. Previously unsupported keys / sequences should be safer now, or even supported now.
- Button widget mouse select state updates work as intended now.

## [0.1.0-alpha.2] - 2026-12-20

### Added

- This file, to track future changes as releases happen.
- Descriptions of previous releases backfilled.
- Workflows include release notes from this file, and this file is included in releases in full.
- Man Page site supports Markdown formatted guides.
- Games can provide their own man pages and guides.
- Vision Engine provides default man page for games.
- Documentation for dev and game server commands.
- Boom submodule now has some markdown and man page documentation.

### Fixed

- Sprite caching now uses more backwards compatible find command.
- Sprite caching ensures at least 1 sprite was cached.
- Wrapped xxhsum tests for xxhsum within bash.
- Login prompt on default game template prints game login when default_cmd is not game.
- No longer erroneously return oldver when calling game from a game command with unsupported args.

## [0.1.0-alpha.1] - 2026-12-18

First release in which boom online works as expected. Tic Tac Toe rendering on RHEL systems (and likely other distros) is broken due to find 4.11+ regex syntax in sprite caching engine.

### Added

- `game users all` added to retain old `game users` functionality.

### Changed

- `game users` now displays only currently approved users of the server.

### Fixed

- Fix broken use case for `calc -i` when the answer was -1 < 0 < 1.
- Remove outdated need for BOOMSITE to be set to initialize boom.
- Add explicit return 1 to game-common initialization.
- Add groff to released app container.
- Expose server on 0.0.0.0 in compose file.

## [0.1.0-alpha] - 2026-12-17 [YANKED]

0.1.0-alpha is the first alpha release of the gameserver. The goal of this pre-release is to get what is currently working out to a deployed environment and to establish better CI/CD for the repository as a whole.

This release led to a number of bug findings and fixes, and no games in this iteration of the engine worked out of the box in the deployed environment. This release also officially marks the first release of boom online.

### Added

- First release of game engine in alpha.
- Release infrastructure and scripts.

