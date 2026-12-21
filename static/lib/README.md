# Gameserver lib

Lib files should be standalone, they are sourced on every gameinit.

## cmdenv

cmdenv provides a sub-terminal environment for a command. This is expected to be used in server interaction TUI features of gameserver.

(TODO)

## stacktrace

A cool exposure of bash env variables that prints a simple stack trace when called from a location. Used in gameserver on error when debuglevel is not 0.

Can also just be run wherever a user desires. See [bash-stacktrace](https://github.com/bahamas10/bash-stacktrace).

## tput

A wrapper around tput that simplifies calls to just use ANSI for most gameserver use cases. Allows games to call tput if necessary with less fork slowdown.

Taken, as more than a couple things in this repository are, from the bash virtuoso [Dave Eddy](https://ysap.sh). See [bash-tput](https://github.com/bahamas10/bash-tput).

## xxhsum

A bash translation of xxhsum for compatibility on systems that don't include it.

Adapted from [xxbash](https://github.com/easyaspi314/xxbash) for gameserver functionality.

Only sources if xxhash is not already a command. This is the hash algorithm used by gameserver API file uploads.

