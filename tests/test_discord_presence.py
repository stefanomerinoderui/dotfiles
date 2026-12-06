"""Run from the repository root: python3 -m unittest discover tests"""

import importlib.util
import sys
import unittest
from pathlib import Path

SCRIPT = Path(__file__).parents[1] / "systemd-user/.local/bin/discord-presence.py"
spec = importlib.util.spec_from_file_location("discord_presence", SCRIPT)
presence = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = presence
spec.loader.exec_module(presence)


def application(app_id, *executables):
    return {
        "id": app_id,
        "name": f"Game {app_id}",
        "executables": [{"os": "win32", "is_launcher": False, **e} for e in executables],
    }


INDEX = presence.build_index(
    [
        application("1", {"name": "rocketleague.exe"}),
        application("2", {"name": "some game/game.exe"}),
        application("3", {"name": "game.exe"}),
        application("4", {"name": "launcher.exe", "is_launcher": True}),
        application("5", {"name": "twin.exe"}),
        application("6", {"name": "twin.exe"}),
        application("7", {"name": "native", "os": "linux"}),
    ]
)


class MatchGameTest(unittest.TestCase):
    def matched_id(self, path):
        game = presence.match_game(INDEX, path)
        return game and game.app_id

    def test_wine_path_ignores_case_and_backslashes(self):
        self.assertEqual(self.matched_id(r"Z:\mnt\Epic\Win64\RocketLeague.exe"), "1")

    def test_most_specific_entry_wins(self):
        self.assertEqual(self.matched_id(r"S:\common\Some Game\Game.exe"), "2")
        self.assertEqual(self.matched_id(r"S:\common\Other\Game.exe"), "3")

    def test_launchers_ambiguous_and_system_executables_are_skipped(self):
        self.assertIsNone(self.matched_id(r"Z:\games\launcher.exe"))
        self.assertIsNone(self.matched_id(r"Z:\games\twin.exe"))
        self.assertIsNone(self.matched_id(r"C:\windows\system32\game.exe"))

    def test_platforms_do_not_mix(self):
        self.assertEqual(self.matched_id("/opt/games/native"), "7")
        self.assertIsNone(self.matched_id("/opt/games/rocketleague"))


class OwnPresenceTest(unittest.TestCase):
    def test_finds_only_clients_of_discord_sockets(self):
        lines = [
            'u_str ESTAB 0 0 /run/user/1000/app/com.discordapp.Discord/discord-ipc-0 10 * 20 users:(("socat",pid=1,fd=5))',
            'u_str ESTAB 0 0 * 20 * 10 users:(("bridge.exe",pid=2,fd=7))',
            'u_str ESTAB 0 0 /run/user/1000/bus 30 * 40 users:(("dbus",pid=3,fd=5))',
            'u_str ESTAB 0 0 * 40 * 30 users:(("other",pid=4,fd=5))',
        ]
        self.assertEqual(presence.parse_ipc_clients("\n".join(lines)), {2})

    def test_related_processes_include_children_and_same_wine_prefix(self):
        processes = [
            presence.Process(pid, parent, "x")
            for pid, parent in [(10, 1), (11, 10), (12, 11), (20, 1), (30, 1)]
        ]
        prefixes = {10: "/prefix", 20: "/prefix", 30: "/another"}
        self.assertEqual(presence.related_pids({10}, processes, prefixes.get), {10, 11, 12, 20})

    def test_unreadable_wine_prefix_is_taken_from_an_ancestor(self):
        processes = [presence.Process(pid, parent, "x") for pid, parent in [(10, 1), (11, 10), (20, 1)]]
        prefixes = {10: "/prefix", 20: "/prefix"}
        self.assertEqual(presence.related_pids({11}, processes, prefixes.get), {10, 11, 20})


class FakeConnection:
    def __init__(self, app_id):
        self.closed = False

    def set_activity(self, started_at):
        pass

    def service(self):
        pass

    def close(self):
        self.closed = True


class SessionTest(unittest.TestCase):
    def setUp(self):
        self.connections = []

        def connect(app_id):
            self.connections.append(FakeConnection(app_id))
            return self.connections[-1]

        self.session = presence.Session(presence.Game("1", "Game"), connect)

    def test_publishes_on_the_first_update(self):
        self.session.update(False)
        self.assertEqual(len(self.connections), 1)

    def test_never_publishes_if_the_game_is_already_connected(self):
        self.session.update(True)
        self.assertEqual(self.connections, [])

    def test_steps_aside_for_good_when_the_game_connects(self):
        self.session.update(False)
        self.session.update(True)
        self.session.update(False)
        self.assertEqual(len(self.connections), 1)
        self.assertTrue(self.connections[0].closed)


if __name__ == "__main__":
    unittest.main()
