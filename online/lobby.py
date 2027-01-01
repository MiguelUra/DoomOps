"""DoomOps rooms and matchmaking. Run behind an HTTPS reverse proxy."""

import argparse
import itertools
import json
import secrets
import socket
import sqlite3
import subprocess
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

CAPACITY = 12
LEASE = 12
VOTE_SECONDS = 15
DEFAULT_PUBLIC_MAX_QUALITY = 240
TEAM_MODES = ("duel", "zone")
FREE_FOR_ALL = "ffa"
MODES = TEAM_MODES + (FREE_FOR_ALL,)
ANY_MODE = "any"
MAPS = ("pueblo", "colonial", "orbital")
PROBE_PREFIX = b"DOOMOPS1"


class RequestError(Exception):
    pass


def balanced_teams(ratings):
    """Compare all equal-size partitions, keeping two clear standouts apart."""
    ranked = sorted(ratings, key=lambda player: (-ratings[player], player))
    half = len(ranked) // 2
    total = sum(ratings.values())
    separate_top = len(ranked) > 2 and ratings[ranked[1]] - ratings[ranked[2]] >= 150

    def evaluate(team):
        strength = abs(2 * sum(ratings[player] for player in team) - total)
        upper_half = len(set(team).intersection(ranked[:half]))
        return strength, abs(2 * upper_half - half)

    candidates = (
        (ranked[0], *rest)
        for rest in itertools.combinations(ranked[1:], half - 1)
        if not separate_top or ranked[1] not in rest
    )
    alfa = set(min(candidates, key=evaluate))
    return {player: int(player not in alfa) for player in ranked}


class Lobby:
    def __init__(self, config):
        self.config = config
        self.public_max_quality = config.get("public_max_quality", DEFAULT_PUBLIC_MAX_QUALITY)
        self.data = Path(config["data"]).resolve()
        self.data.mkdir(parents=True, exist_ok=True)
        self.db = sqlite3.connect(self.data / "ratings.sqlite3", check_same_thread=False)
        self.db.execute(
            "CREATE TABLE IF NOT EXISTS players "
            "(id TEXT PRIMARY KEY, rating INTEGER NOT NULL, games INTEGER NOT NULL)"
        )
        self.lock = threading.Lock()
        self.players = {}
        self.queue = []
        self.rooms = {}
        self.vote_rotation = 0

    def authenticate(self, token):
        if not token:
            if len(self.players) >= 512:
                raise RequestError("Servicio ocupado. Inténtalo en unos segundos.")
            token = secrets.token_urlsafe(32)
            with self.db:
                self.db.execute("INSERT INTO players VALUES (?, 1000, 0)", (token,))
        elif len(token) != 43 or not self.db.execute(
            "SELECT 1 FROM players WHERE id = ?", (token,)
        ).fetchone():
            raise RequestError("Identidad inválida. Restablece el perfil online.")
        entry = self.players.setdefault(token, {})
        entry["seen"] = time.monotonic()
        return token, entry

    def leave(self, token):
        if token in self.queue:
            self.queue.remove(token)
        room_key = self.players[token].pop("room", None)
        room = self.rooms.get(room_key)
        if not room or room["phase"] == "match":
            return
        room["members"].remove(token)
        room["votes"].pop(token, None)
        if not room["members"]:
            del self.rooms[room_key]
        elif room["owner"] == token:
            room["owner"] = room["members"][0]
        if room["phase"] == "vote":
            room["deadline"] = max(room["deadline"], time.monotonic() + 5)

    def new_room(self, members, public, map_id="pueblo", mode="duel", search_mode=ANY_MODE):
        key = secrets.token_hex(4).upper()
        while key in self.rooms:
            key = secrets.token_hex(4).upper()
        room = {
            "key": key, "phase": "private", "public": public, "members": members,
            "owner": members[0], "map": map_id, "mode": mode, "votes": {},
        }
        if public:
            room["phase"] = "vote"
            room["deadline"] = time.monotonic() + VOTE_SECONDS
            room["search_mode"] = search_mode
            first = self.vote_rotation % len(MAPS)
            if search_mode == ANY_MODE:
                modes = MODES if all(self.players[token].get("ffa") for token in members) else TEAM_MODES
                index = (self.vote_rotation // len(MAPS)) % len(modes)
                first_mode, second_mode = modes[index], modes[(index + 1) % len(modes)]
            else:
                first_mode = second_mode = search_mode
            room["choices"] = [(MAPS[first], first_mode),
                               (MAPS[(first + 1) % len(MAPS)], second_mode)]
            self.vote_rotation += 1
        self.rooms[key] = room
        for token in members:
            self.players[token]["room"] = key
        return room

    def requeue(self, room):
        self.rooms.pop(room["key"], None)
        for token in room["members"]:
            player = self.players.get(token)
            if player and player.get("room") == room["key"]:
                player.pop("room", None)
                self.queue.append(token)

    def search_mode(self, token):
        return self.players[token].get("search_mode", ANY_MODE)

    def accepts_modes(self, token, modes):
        search_mode = self.search_mode(token)
        return (FREE_FOR_ALL not in modes or self.players[token].get("ffa", False)) and (
            search_mode == ANY_MODE or modes == {search_mode}
        )

    def next_public_group(self, eligible, now):
        def queued_at(token):
            return self.players[token]["queued_at"]

        candidates = []
        for mode in MODES + (ANY_MODE,):
            requested = [token for token in eligible if self.search_mode(token) == mode]
            if not requested:
                continue
            compatible = requested if mode == ANY_MODE else [
                token for token in eligible if self.accepts_modes(token, {mode})
            ]
            count = min(CAPACITY, len(compatible))
            if mode != FREE_FOR_ALL:
                count -= count % 2
            if count < self.config["public_min"]:
                continue
            members = compatible[:count]
            # Incluye a quien lleva más tiempo pidiendo este modo, incluso al llenar con comodines.
            oldest = min(requested, key=queued_at)
            if oldest not in members:
                members[-1] = oldest
            if count < CAPACITY and now - min(map(queued_at, members)) < 10:
                continue
            candidates.append((queued_at(oldest), mode, members))
        if not candidates:
            return None
        _, mode, members = min(candidates, key=lambda group: group[0])
        return mode, members

    def match_port(self):
        occupied = {room.get("port") for room in self.rooms.values()}
        first = self.config["first_port"]
        return next(
            (port for port in range(first, first + self.config["matches"]) if port not in occupied),
            None,
        )

    def start_match(self, room):
        port = self.match_port()
        if port is None:
            raise RequestError("Los servidores de partida están ocupados. Espera un momento.")
        ratings = {
            token: self.db.execute("SELECT rating FROM players WHERE id = ?", (token,)).fetchone()[0]
            for token in room["members"]
        }
        tickets = {token: secrets.token_urlsafe(32) for token in ratings}
        if room["mode"] == FREE_FOR_ALL:
            teams = {token: seat for seat, token in enumerate(ratings)}
        else:
            teams = balanced_teams(ratings)
        manifest = self.data / f"{room['key']}.json"
        result = manifest.with_suffix(".result.json")
        manifest.write_text(json.dumps({
            "port": port, "map": room["map"], "mode": room["mode"],
            "tickets": {tickets[token]: teams[token] for token in tickets},
        }), encoding="utf-8")
        command = [self.config["game"], "--headless", "--log-file", str(manifest.with_suffix(".log"))]
        if self.config.get("project"):
            command += ["--path", self.config["project"]]
        if self.config.get("pack"):
            command += ["--main-pack", self.config["pack"]]
        command += ["--", "--dedicated-manifest=" + str(manifest)]
        try:
            process = subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except OSError as error:
            manifest.unlink(missing_ok=True)
            raise RequestError("El VPS no pudo arrancar DoomOps.") from error
        room.update(phase="match", port=port, tickets=tickets, teams=teams,
                    ratings=ratings, process=process, manifest=manifest, result=result)
        print(f"Partida {room['key']} {room['map']} {room['mode']} UDP {port}", flush=True)

    def save_result(self, room):
        if not room["public"] or room["mode"] == FREE_FOR_ALL or not room["result"].is_file():
            return
        try:
            winner = json.loads(room["result"].read_text(encoding="utf-8")).get("winner")
        except (OSError, ValueError, AttributeError) as error:
            print(f"Resultado ilegible para {room['key']}: {error}", flush=True)
            return
        if winner not in (-1, 0, 1):
            return
        ratings, teams = room["ratings"], room["teams"]
        average = [sum(ratings[p] for p in ratings if teams[p] == t) * 2 / len(ratings) for t in (0, 1)]
        with self.db:
            for token in ratings:
                team = teams[token]
                result = 0.5 if winner == -1 else float(team == winner)
                expected = 1 / (1 + 10 ** ((average[1 - team] - average[team]) / 400))
                self.db.execute(
                    "UPDATE players SET rating = MAX(100, rating + ?), games = games + 1 WHERE id = ?",
                    (round(32 * (result - expected)), token),
                )

    def tick(self):
        now = time.monotonic()
        for token, player in list(self.players.items()):
            if now - player["seen"] > LEASE:
                self.leave(token)
                self.players.pop(token)
        for room in list(self.rooms.values()):
            if room["phase"] == "match":
                if room["process"].poll() is None:
                    continue
                self.save_result(room)
                room["manifest"].unlink(missing_ok=True)
                room["result"].unlink(missing_ok=True)
                self.rooms.pop(room["key"])
                for token in room["members"]:
                    player = self.players.get(token, {})
                    if player.get("room") == room["key"]:
                        player.pop("room")
            elif room["phase"] == "vote" and room["deadline"] <= now and self.match_port():
                if len(room["members"]) < self.config["public_min"]:
                    self.requeue(room)
                    continue
                counts = [list(room["votes"].values()).count(index) for index in range(2)]
                choice = secrets.choice([i for i in range(2) if counts[i] == max(counts)])
                map_id, mode = room["choices"][choice]
                if mode in TEAM_MODES and len(room["members"]) % 2:
                    self.requeue(room)
                    continue
                room["map"], room["mode"] = map_id, mode
                try:
                    self.start_match(room)
                except RequestError as error:
                    print(error, flush=True)
                    room["deadline"] = now + 5

        # Calidad de ruta primero. Con más espera se amplía el margen hasta el techo.
        eligible = [
            token for token in self.queue if self.players[token]["quality"]
            <= min(self.public_max_quality, 110 + 3 * (now - self.players[token]["queued_at"]))
        ]
        eligible.sort(key=lambda token: (self.players[token]["quality"], self.players[token]["queued_at"]))
        for room in self.rooms.values():
            if room["phase"] != "vote" or room["deadline"] - now < 5:
                continue
            offered = {mode for _, mode in room["choices"]}
            compatible = [token for token in eligible if self.accepts_modes(token, offered)]
            available = min(CAPACITY - len(room["members"]), len(compatible))
            if offered.intersection(TEAM_MODES) and (len(room["members"]) + available) % 2:
                available = max(0, available - 1)
            for token in compatible[:available]:
                eligible.remove(token)
                self.queue.remove(token)
                self.players[token]["room"] = room["key"]
                room["members"].append(token)
        if not self.match_port():
            return
        group = self.next_public_group(eligible, now)
        if group is None:
            return
        mode, members = group
        self.new_room(members, True, search_mode=mode)
        for token in members:
            self.queue.remove(token)

    def dispatch(self, path, token, value):
        key = self.players[token].get("room")
        room = self.rooms.get(key)
        if path == "/v1/status":
            return self.status(token, room)
        if path == "/v1/leave":
            self.leave(token)
            return {"state": "idle"}
        if path == "/v1/start":
            if not room or room["phase"] != "private" or room["owner"] != token:
                raise RequestError("Solo el anfitrión puede iniciar la sala privada.")
            if len(room["members"]) < 2:
                raise RequestError("Hace falta al menos otro jugador.")
            if room["mode"] in TEAM_MODES and len(room["members"]) % 2:
                raise RequestError("Hace falta un número par de jugadores (2–12).")
            self.start_match(room)
        elif path == "/v1/vote":
            choice = value.get("choice")
            if not room or room["phase"] != "vote" or choice not in (0, 1):
                raise RequestError("La votación está cerrada.")
            room["votes"][token] = int(choice)
        elif path in ("/v1/create", "/v1/join", "/v1/queue"):
            if room or token in self.queue:
                raise RequestError("Ya estás en una sala o en la cola.")
            if path == "/v1/create":
                map_id, mode = value.get("map"), value.get("mode")
                if map_id not in MAPS or mode not in MODES:
                    raise RequestError("Elige un mapa y modo disponibles.")
                room = self.new_room([token], False, map_id, mode)
            elif path == "/v1/join":
                target = self.rooms.get(str(value.get("code", "")).strip().upper())
                if not target or target["phase"] != "private" or len(target["members"]) == CAPACITY:
                    raise RequestError("Código inválido, sala llena o partida en curso.")
                if target["mode"] == FREE_FOR_ALL and value.get("ffa") is not True:
                    raise RequestError("Actualiza DoomOps para jugar Todos contra todos.")
                target["members"].append(token)
                self.players[token]["room"] = target["key"]
                room = target
            else:
                search_mode = value.get("mode", ANY_MODE)
                supports_ffa = value.get("ffa") is True
                if search_mode not in MODES + (ANY_MODE,):
                    raise RequestError("Elige un modo disponible para buscar partida.")
                if search_mode == FREE_FOR_ALL and not supports_ffa:
                    raise RequestError("Actualiza DoomOps para jugar Todos contra todos.")
                ping, jitter, loss = (value.get(field) for field in ("ping", "jitter", "loss"))
                if not all(type(x) in (int, float) and 0 <= x <= 1000 for x in (ping, jitter, loss)) or loss > 40:
                    raise RequestError("La conexión al servidor es inestable o demasiado lenta.")
                quality = ping + 0.5 * jitter + loss
                if quality > self.public_max_quality:
                    raise RequestError(
                        f"La conexión supera el límite de la búsqueda pública ({quality:.0f} de {self.public_max_quality} puntos)."
                    )
                self.players[token].update(
                    ping=ping, quality=quality, queued_at=time.monotonic(),
                    ffa=supports_ffa, search_mode=search_mode,
                )
                self.queue.append(token)
        else:
            raise RequestError("Operación desconocida.")
        return self.status(token, room)

    def status(self, token, room):
        if not room:
            if token in self.queue:
                mode = self.search_mode(token)
                waiting = len(self.queue) if mode == ANY_MODE else sum(
                    self.accepts_modes(other, {mode}) for other in self.queue
                )
                return {"state": "queue", "mode": mode, "ping": self.players[token]["ping"], "waiting": waiting}
            return {"state": "idle"}
        response = {"state": room["phase"], "count": len(room["members"])}
        if room["phase"] == "private":
            response.update(code=room["key"], owner=room["owner"] == token, map=room["map"], mode=room["mode"])
        elif room["phase"] == "vote":
            response.update(choices=room["choices"], mode=room.get("search_mode", ANY_MODE),
                            vote=room["votes"].get(token, -1),
                            seconds=max(0, int(room["deadline"] - time.monotonic() + 1)))
        else:
            response.update(host=self.config["public_host"], port=room["port"], ticket=room["tickets"][token])
        return response


class Handler(BaseHTTPRequestHandler):
    def setup(self):
        self.request.settimeout(5)
        super().setup()

    def do_GET(self):
        if self.path == "/v1/health":
            self.reply(200, {"ok": True, "host": self.server.lobby.config["public_host"],
                             "probe_port": self.server.lobby.config["probe_port"],
                             "queue_modes": MODES})
        else:
            self.reply(404, {"error": "Ruta desconocida."})

    def do_POST(self):
        try:
            size = int(self.headers.get("Content-Length", 0))
            if not 0 < size <= 2048:
                raise RequestError("Solicitud inválida.")
            value = json.loads(self.rfile.read(size))
            if not isinstance(value, dict):
                raise RequestError("Solicitud inválida.")
            token = self.headers.get("Authorization", "").removeprefix("Bearer ")
            lobby = self.server.lobby
            with lobby.lock:
                if not token and self.path != "/v1/session":
                    raise RequestError("Primero abre una sesión.")
                token, _ = lobby.authenticate(token)
                if self.path == "/v1/session":
                    response = {"token": token}
                else:
                    response = lobby.dispatch(self.path, token, value)
            self.reply(200, response)
        except (ValueError, RequestError) as error:
            self.reply(400, {"error": str(error) if isinstance(error, RequestError) else "JSON inválido."})

    def reply(self, status, value):
        output = json.dumps(value, ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(output)))
        self.end_headers()
        self.wfile.write(output)

    def log_message(self, *_args):
        pass


def maintain(lobby, probe):
    while True:
        try:
            payload, address = probe.recvfrom(64)
            if len(payload) == 16 and payload.startswith(PROBE_PREFIX):
                probe.sendto(payload, address)
        except (TimeoutError, ConnectionResetError):
            pass
        finally:
            if time.monotonic() - maintain.last_tick >= 0.25:
                with lobby.lock:
                    lobby.tick()
                maintain.last_tick = time.monotonic()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("config", type=Path)
    args = parser.parse_args()
    config = json.loads(args.config.read_text(encoding="utf-8-sig"))
    config.setdefault("bind", "127.0.0.1")
    config.setdefault("port", 8080)
    config.setdefault("probe_port", 7776)
    config.setdefault("first_port", 7777)
    config.setdefault("matches", 4)
    config.setdefault("public_min", 4)
    config.setdefault("public_max_quality", DEFAULT_PUBLIC_MAX_QUALITY)
    if config["public_min"] not in range(2, CAPACITY + 1, 2):
        parser.error("public_min debe ser par, entre 2 y 12")
    if type(config["public_max_quality"]) is not int or config["public_max_quality"] <= 0:
        parser.error("public_max_quality debe ser un entero positivo")
    if (config["matches"] < 1 or config["first_port"] < 1
            or config["first_port"] + config["matches"] > 65536
            or config["probe_port"] in range(config["first_port"], config["first_port"] + config["matches"])):
        parser.error("puertos UDP solapados o fuera de rango")
    lobby = Lobby(config)
    probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    probe.bind((config.get("udp_bind", "0.0.0.0"), config["probe_port"]))
    probe.settimeout(0.25)
    maintain.last_tick = 0
    threading.Thread(target=maintain, args=(lobby, probe), daemon=True).start()
    with ThreadingHTTPServer((config["bind"], config["port"]), Handler) as server:
        server.lobby = lobby
        print(f"DoomOps API {config['bind']}:{config['port']} · sonda UDP {config['probe_port']}", flush=True)
        server.serve_forever()


if __name__ == "__main__":
    main()
