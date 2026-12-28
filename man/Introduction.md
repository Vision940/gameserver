# Welcome to the Game Server!

The game server is a locally hosted platform for bash terminal games.

Most games served here will use the shared **Vision Engine** infrastructure. The goal of this engine is to simplify the process of creating interactive terminal-based games.

This server is currently in a pre-release closed alpha state. Incomplete games and/or bugs are to be expected.

## First Time Setup

The initialization script for the game server is hosted at the [server root](/). To request a user account from a client machine, follow these steps:

```bash
# Ensure client can see server
curl {{ url }}

# Source initialization script for client
source <(curl -sfL {{ url }})

# Request user account
gameinit -u USERNAME -c

# Wait for an admin to approve request

# Log in to server and set password
game login
```

Once approved, clients are free to run any game on the server! See [game](/man/server/game) for an up-to-date list of server games.

## Returning User Login

To log in on a machine after account creation, users can simply run:

```bash
source <(curl -sfL {{ url }}) -u USERNAME

# -- or -- #

source <(curl -sfL {{ url }})
gameinit -u USERNAME
```

Some users might want to run the server in their environment by default from `.bashrc`. A simple way to do this might be:

```bash
source-gs() {
  local gs
  gs="$(curl -m 2 -sfL {{ url }})" || return

  if [[ -n "$gs" ]]; then
    source <(echo "$gs") || return
    declare -F gameinit &>/dev/null || return
    gameinit -u USERNAME || return
    declare -F game &>/dev/null && return 0
  fi

  return 1
}
source-gs || {
  echo "Could not source gameserver"
}
```

The above function could also be defined without being run to make game server initialization as simple as running `source-gs` in a terminal session.

## Engine Performance

If the engine is performing poorly, try making your terminal smaller or using a different terminal emulator. Modern terminal emulators should have no trouble running the engine at 30 frames per second when the optional bash loadable builtins are enabled. Run a game with `-v` to see the FPS display in the top left and to see debug about if the loadable builtins are successfully loading in your environment.

## FAQ

### Why Bash?

The idea behind this server is that clients on any machine can play a game as themselves directly from a terminal on any machine. Bash is readily available on most possible clients, and the server does not require many dependencies other than pure bash. The server could send out executable files, but those could be restricted by platform/architecture. Ideally, using bash avoids these issues.

Realistically, this project developed out of the idea of making a bash [command line game](/man/boom/boominit) available over the internet instead of the filesystem. That game was also in desperate need of a rewrite, as the original bash implementation was built on sand. The entire Vision Engine project grew out of that, and here we are.

### How Can I Trust Server Code?
There is something of an unspoken contract that seems appropriate as an answer to this question. What the server requests from the user is to source its code into their terminal environment. In return, the server trusts the user to not abuse the methods it provides to cheat at its games. Thus, trusting the server's code is a two way street.

Just as both the client and server must trust each other for this to work, both also have mechanisms of avoidance if that trust is broken. If the server breaks a user's trust, they can stop using it. A fresh terminal session is completely free of server code. Similarly, if a user breaks the server's trust, they will be banned by an administrator. Either side can turn off of the metaphorical "street of trust" at any time.

Ultimately, though, the point of this server is fun. All source code is FOSS and publicly available at [GitHub](https://github.com/Vision940/gameserver) for review. If something on this server is concerning to you, please contribute a fix or create an issue!

