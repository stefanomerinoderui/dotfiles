#!/usr/bin/env python3
"""Show "Playing <game>" on Discord for games that have no Rich Presence of their own.

Running processes are matched against Discord's public list of detectable games.
The daemon publishes a basic activity under that game's
application id. If the game (or the RPC bridge in its Wine prefix) opens its own
connection to Discord, the daemon steps aside until the game exits.

Optional config, ~/.config/discord-presence/config.json:
    {"ignore": ["Game name or application id"]}
"""

import argparse
import json
import logging
import os
import re
import select
import signal
import socket
import struct
import subprocess
import sys
import time
import urllib.request
import uuid
from dataclasses import dataclass
from pathlib import Path

DATABASE_URL = "https://discord.com/api/v9/applications/detectable"
USER_AGENT = "discord-presence/1.0"
DATABASE_MAX_AGE_SEC = 7 * 24 * 3600
DATABASE_RETRY_SEC = 3600
DOWNLOAD_TIMEOUT_SEC = 60

POLL_INTERVAL_SEC = 10
IPC_TIMEOUT_SEC = 5

OP_HANDSHAKE, OP_FRAME, OP_CLOSE, OP_PING, OP_PONG = range(5)
HEADER = struct.Struct("<II")

HOME = Path.home()
CACHE_PATH = Path(os.environ.get("XDG_CACHE_HOME", HOME / ".cache")) / "discord-presence/detectable.json"
CONFIG_PATH = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config")) / "discord-presence/config.json"
RUNTIME_DIR = Path(os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}"))
IPC_SUBDIRS = ("", "app/com.discordapp.Discord")

SS_USER_PID = re.compile(r"pid=(\d+)")
IPC_SOCKET_NAME = re.compile(r"/discord-ipc-\d$")

log = logging.getLogger("discord-presence")


@dataclass(frozen=True)
class Game:
    app_id: str
    name: str


@dataclass(frozen=True)
class Process:
    pid: int
    parent: int
    executable: str


# --- game database ---------------------------------------------------------


def build_index(applications):
    """Map (is_windows, file name) to the (path components, Game) entries ending in it."""
    index = {}
    for application in applications:
        game = Game(application["id"], application["name"])
        for entry in application.get("executables") or []:
            name = entry.get("name", "").lower()
            # ">name" entries need argument matching and launchers are not the game.
            if entry.get("is_launcher") or not name or name.startswith(">"):
                continue
            if entry.get("os") not in ("win32", "linux"):
                continue
            parts = tuple(name.split("/"))
            index.setdefault((entry["os"] == "win32", parts[-1]), []).append((parts, game))
    return index


def match_game(index, executable):
    """Return the game for an executable path, or None if unknown or ambiguous."""
    path = executable.replace("\\", "/").lower()
    is_windows = path.endswith(".exe")
    if is_windows and path[1:].startswith(":/windows/"):
        return None
    parts = tuple(path.split("/"))
    matches = [
        (len(wanted), game)
        for wanted, game in index.get((is_windows, parts[-1]), [])
        if parts[-len(wanted) :] == wanted
    ]
    if not matches:
        return None
    best = max(length for length, _ in matches)
    games = {game for length, game in matches if length == best}
    return games.pop() if len(games) == 1 else None


def download_database():
    request = urllib.request.Request(DATABASE_URL, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=DOWNLOAD_TIMEOUT_SEC) as response:
        payload = response.read()
    json.loads(payload)  # never replace a good cache with a broken download
    CACHE_PATH.parent.mkdir(parents=True, exist_ok=True)
    partial = CACHE_PATH.with_suffix(".part")
    partial.write_bytes(payload)
    partial.replace(CACHE_PATH)


class Database:
    def __init__(self):
        self.index = {}
        self._loaded_mtime = None
        self._next_download = 0.0

    def refresh(self):
        """Download the list when stale and (re)load it; a stale cache beats none."""
        mtime = CACHE_PATH.stat().st_mtime if CACHE_PATH.exists() else 0.0
        if time.time() - mtime > DATABASE_MAX_AGE_SEC and time.monotonic() >= self._next_download:
            self._next_download = time.monotonic() + DATABASE_RETRY_SEC
            try:
                download_database()
                mtime = CACHE_PATH.stat().st_mtime
            except (OSError, ValueError) as error:
                log.warning("could not download the game list: %s", error)
        if mtime and mtime != self._loaded_mtime:
            try:
                self.index = build_index(json.loads(CACHE_PATH.read_bytes()))
                self._loaded_mtime = mtime
            except (OSError, ValueError, KeyError, TypeError) as error:
                log.error("could not load %s: %s", CACHE_PATH, error)
                CACHE_PATH.unlink(missing_ok=True)


def load_ignored():
    try:
        config = json.loads(CONFIG_PATH.read_text())
        return {str(item).lower() for item in config.get("ignore", [])}
    except FileNotFoundError:
        return set()
    except (OSError, ValueError, AttributeError, TypeError) as error:
        log.warning("ignoring invalid config %s: %s", CONFIG_PATH, error)
        return set()


# --- processes -------------------------------------------------------------


def list_processes():
    """Processes owned by the current user."""
    processes = []
    for directory in Path("/proc").iterdir():
        if not directory.name.isdigit():
            continue
        try:
            if directory.stat().st_uid != os.getuid():
                continue
            executable = (directory / "cmdline").read_bytes().split(b"\0", 1)[0]
            # The command name in "stat" may contain spaces, so split after it.
            parent = int((directory / "stat").read_text().rsplit(")", 1)[1].split()[1])
        except (OSError, ValueError, IndexError):
            continue  # the process exited while being read
        if executable:
            processes.append(Process(int(directory.name), parent, os.fsdecode(executable)))
    return processes


def wine_prefix(pid):
    try:
        environment = Path(f"/proc/{pid}/environ").read_bytes().split(b"\0")
    except OSError:
        return None
    for variable in environment:
        if variable.startswith(b"WINEPREFIX="):
            return os.path.normpath(os.fsdecode(variable.split(b"=", 1)[1]))
    return None


def inherited_prefix(pid, processes, prefix_of):
    """The Wine prefix of a process or, failing that, of its closest ancestor.

    Anti-cheat protected games do not let us read their environment.
    """
    parents = {p.pid: p.parent for p in processes}
    while pid in parents:
        prefix = prefix_of(pid)
        if prefix:
            return prefix
        pid = parents[pid]
    return None


def related_pids(game_pids, processes, prefix_of=wine_prefix):
    """The game processes, their descendants and everything sharing their Wine prefix."""
    related = set(game_pids)
    pending = list(related)
    while pending:
        parent = pending.pop()
        children = [p.pid for p in processes if p.parent == parent and p.pid not in related]
        related.update(children)
        pending.extend(children)
    prefixes = {inherited_prefix(pid, processes, prefix_of) for pid in game_pids} - {None}
    if prefixes:
        related.update(p.pid for p in processes if prefix_of(p.pid) in prefixes)
    return related


def parse_ipc_clients(ss_output):
    """PIDs on the client end of any Discord IPC connection, from `ss -xpH` output."""
    sockets = []
    for line in ss_output.splitlines():
        fields = line.split()
        if len(fields) >= 8:
            local_path, local_inode, peer_inode = fields[4], fields[5], fields[7]
            sockets.append((local_path, local_inode, peer_inode, set(map(int, SS_USER_PID.findall(line)))))
    client_inodes = {peer for path, _, peer, _ in sockets if IPC_SOCKET_NAME.search(path)}
    return {pid for _, inode, _, pids in sockets if inode in client_inodes for pid in pids}


def ipc_clients():
    result = subprocess.run(
        ["ss", "-xpH"], capture_output=True, text=True, check=True, timeout=IPC_TIMEOUT_SEC
    )
    return parse_ipc_clients(result.stdout)


# --- Discord IPC -----------------------------------------------------------


class DiscordConnection:
    """One IPC connection; Discord drops the activity as soon as it closes."""

    def __init__(self, app_id):
        self._socket = self._connect()
        try:
            self._send(OP_HANDSHAKE, {"v": 1, "client_id": app_id})
            self._expect_success()
        except OSError:
            self.close()
            raise

    @staticmethod
    def _connect():
        for subdir in IPC_SUBDIRS:
            for number in range(10):
                connection = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
                connection.settimeout(IPC_TIMEOUT_SEC)
                try:
                    connection.connect(str(RUNTIME_DIR / subdir / f"discord-ipc-{number}"))
                    return connection
                except OSError:
                    connection.close()
        raise ConnectionError("Discord is not running (no IPC socket accepts connections)")

    def set_activity(self, started_at):
        self._send(
            OP_FRAME,
            {
                "cmd": "SET_ACTIVITY",
                "args": {"pid": os.getpid(), "activity": {"timestamps": {"start": int(started_at * 1000)}}},
                "nonce": str(uuid.uuid4()),
            },
        )
        self._expect_success()

    def service(self):
        """Answer pings and raise ConnectionError if Discord closed the connection."""
        while select.select([self._socket], [], [], 0)[0]:
            opcode, payload = self._receive()
            if opcode == OP_PING:
                self._send(OP_PONG, payload)

    def close(self):
        self._socket.close()

    def _expect_success(self):
        opcode, payload = self._receive()
        if opcode == OP_CLOSE or payload.get("evt") == "ERROR":
            raise ConnectionError(f"Discord rejected the request: {payload}")

    def _send(self, opcode, payload):
        body = json.dumps(payload).encode()
        self._socket.sendall(HEADER.pack(opcode, len(body)) + body)

    def _receive(self):
        opcode, length = HEADER.unpack(self._read_exactly(HEADER.size))
        try:
            return opcode, json.loads(self._read_exactly(length))
        except ValueError as error:
            raise ConnectionError(f"invalid reply from Discord: {error}") from error

    def _read_exactly(self, length):
        data = b""
        while len(data) < length:
            chunk = self._socket.recv(length - len(data))
            if not chunk:
                raise ConnectionError("Discord closed the connection")
            data += chunk
        return data


# --- daemon ----------------------------------------------------------------


class Session:
    """Presence state of one running game."""

    def __init__(self, game, connect=DiscordConnection):
        self.game = game
        self.started_at = time.time()
        self._connect = connect
        self._connection = None
        self.has_own_presence = False

    def update(self, has_own_presence):
        if has_own_presence and not self.has_own_presence:
            log.info("%s has its own Rich Presence, staying quiet", self.game.name)
            self.has_own_presence = True
            self.close()
        if self.has_own_presence:
            return
        try:
            if self._connection:
                self._connection.service()
            else:
                self._publish()
        except OSError as error:
            log.warning("%s: %s (will retry)", self.game.name, error)
            self.close()

    def _publish(self):
        connection = self._connect(self.game.app_id)
        try:
            connection.set_activity(self.started_at)
        except OSError:
            connection.close()
            raise
        self._connection = connection
        log.info("showing %s", self.game.name)

    def close(self):
        if self._connection:
            self._connection.close()
            self._connection = None


def find_games(index, processes, ignored):
    """Map each running, non-ignored game to its process ids."""
    games = {}
    for process in processes:
        game = match_game(index, process.executable)
        if game and not ignored & {game.app_id, game.name.lower()}:
            games.setdefault(game, set()).add(process.pid)
    return games


def tick(database, sessions):
    database.refresh()
    processes = list_processes()
    games = find_games(database.index, processes, load_ignored())
    for game in set(sessions) - set(games):
        log.info("%s closed", game.name)
        sessions.pop(game).close()
    if not games:
        return
    try:
        clients = ipc_clients() - {os.getpid()}
    except (OSError, subprocess.SubprocessError) as error:
        # Without this check we could overwrite a game's own presence.
        log.error("cannot inspect Discord connections: %s", error)
        return
    for game, pids in games.items():
        if game not in sessions:
            log.info("detected %s", game.name)
            sessions[game] = Session(game)
        sessions[game].update(bool(clients & related_pids(pids, processes)))


def list_games(database):
    database.refresh()
    processes = list_processes()
    clients = ipc_clients()
    for game, pids in find_games(database.index, processes, load_ignored()).items():
        own = "yes" if clients & related_pids(pids, processes) else "no"
        print(f"{game.name} (id {game.app_id}, pids {sorted(pids)}, connected to Discord: {own})")


def run(database):
    sessions = {}
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    try:
        while True:
            tick(database, sessions)
            time.sleep(POLL_INTERVAL_SEC)
    finally:
        for session in sessions.values():
            session.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--list", action="store_true", help="print detected games and exit")
    arguments = parser.parse_args()
    logging.basicConfig(level=logging.INFO, format="%(levelname)s: %(message)s")
    if arguments.list:
        list_games(Database())
    else:
        run(Database())


if __name__ == "__main__":
    main()
