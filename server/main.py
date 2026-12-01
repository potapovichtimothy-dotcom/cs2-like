import asyncio
import json
import os
import re
import secrets
import time
from dataclasses import dataclass, field
from http import HTTPStatus

from websockets.asyncio.server import ServerConnection, serve
from websockets.datastructures import Headers
from websockets.exceptions import ConnectionClosed
from websockets.http11 import Response

MAX_PLAYERS_PER_ROOM = 10
MAX_MESSAGE_BYTES = 4096
ROOM_PATTERN = re.compile(r"^[A-Za-z0-9_-]{3,32}$")
NAME_PATTERN = re.compile(r"^[^\x00-\x1f]{1,20}$")
VALID_TEAMS = {"T", "CT"}
rooms: dict[str, "Room"] = {}


@dataclass
class Player:
    player_id: str
    websocket: ServerConnection
    name: str
    team: str
    x: float = -18.0
    z: float = 0.0
    yaw: float = 0.0
    health: int = 100
    last_hit_at: float = 0.0

    def public_state(self) -> dict:
        return {
            "id": self.player_id,
            "name": self.name,
            "team": self.team,
            "x": self.x,
            "z": self.z,
            "yaw": self.yaw,
            "health": self.health,
        }


@dataclass
class Room:
    players: dict[str, Player] = field(default_factory=dict)
    lock: asyncio.Lock = field(default_factory=asyncio.Lock)
    bomb_expires_at: float = 0.0
    round_result: str = ""

    def snapshot(self) -> list[dict]:
        return [player.public_state() for player in self.players.values()]

    def public_state(self) -> dict:
        if self.bomb_expires_at and time.monotonic() >= self.bomb_expires_at:
            self.bomb_expires_at = 0.0
            self.round_result = "exploded"
        return {
            "type": "state",
            "players": self.snapshot(),
            "bomb_planted": self.bomb_expires_at > 0,
            "bomb_timer": max(0.0, self.bomb_expires_at - time.monotonic()),
            "round_result": self.round_result,
        }


async def send_json(websocket: ServerConnection, message: dict) -> None:
    await websocket.send(json.dumps(message, separators=(",", ":")))


async def broadcast(room: Room) -> None:
    message = json.dumps(room.public_state(), separators=(",", ":"))
    results = await asyncio.gather(
        *(player.websocket.send(message) for player in list(room.players.values())),
        return_exceptions=True,
    )
    for player, result in zip(list(room.players.values()), results):
        if isinstance(result, Exception):
            await player.websocket.close(code=1011, reason="Send failed")


async def error_and_close(websocket: ServerConnection, reason: str) -> None:
    await send_json(websocket, {"type": "error", "message": reason})
    await websocket.close(code=1008, reason=reason[:120])


async def health_check(_connection: ServerConnection, request) -> Response | None:
    if request.path == "/healthz":
        return Response(
            HTTPStatus.OK,
            "OK",
            Headers([("Content-Type", "text/plain; charset=utf-8")]),
            b"ok\n",
        )
    return None


async def handle_client(websocket: ServerConnection) -> None:
    room_code = ""
    player_id = ""
    joined_room: Room | None = None
    try:
        async for raw_message in websocket:
            if len(raw_message.encode("utf-8")) > MAX_MESSAGE_BYTES:
                await error_and_close(websocket, "Message too large")
                return
            try:
                message = json.loads(raw_message)
            except json.JSONDecodeError:
                await error_and_close(websocket, "Invalid JSON")
                return
            if not isinstance(message, dict):
                await error_and_close(websocket, "Expected a JSON object")
                return

            if joined_room is None:
                if message.get("type") != "join":
                    await error_and_close(websocket, "Join a room first")
                    return
                room_code = message.get("room", "")
                name = message.get("name", "Игрок")
                team = message.get("team", "")
                if not isinstance(room_code, str) or not ROOM_PATTERN.fullmatch(room_code):
                    await error_and_close(websocket, "Invalid room code")
                    return
                if not isinstance(name, str) or not NAME_PATTERN.fullmatch(name.strip()):
                    await error_and_close(websocket, "Invalid player name")
                    return
                if team not in VALID_TEAMS:
                    await error_and_close(websocket, "Invalid team")
                    return
                room = rooms.setdefault(room_code, Room())
                async with room.lock:
                    if len(room.players) >= MAX_PLAYERS_PER_ROOM:
                        await error_and_close(websocket, "Room is full")
                        return
                    player_id = secrets.token_urlsafe(9)
                    spawn_x = -18.0 if team == "T" else 18.0
                    same_team = sum(existing.team == team for existing in room.players.values())
                    spawn_z = (same_team - 2) * 1.4
                    player = Player(player_id, websocket, name.strip(), team, x=spawn_x, z=spawn_z)
                    room.players[player_id] = player
                    joined_room = room
                    await send_json(websocket, {
                        "type": "welcome",
                        "id": player_id,
                        "players": room.snapshot(),
                        "bomb_planted": room.bomb_expires_at > 0,
                        "bomb_timer": max(0.0, room.bomb_expires_at - time.monotonic()),
                        "round_result": room.round_result,
                    })
                    await broadcast(room)
                continue

            async with joined_room.lock:
                player = joined_room.players.get(player_id)
                if player is None:
                    return
                message_type = message.get("type")
                if message_type == "state":
                    try:
                        x = float(message.get("x"))
                        z = float(message.get("z"))
                        yaw = float(message.get("yaw"))
                    except (TypeError, ValueError):
                        await error_and_close(websocket, "Invalid player state")
                        return
                    if not all(map(lambda value: value == value and abs(value) < 10000, (x, z, yaw))):
                        await error_and_close(websocket, "Invalid player state")
                        return
                    player.x = max(-21.2, min(21.2, x))
                    player.z = max(-14.2, min(14.2, z))
                    player.yaw = yaw
                    await broadcast(joined_room)
                elif message_type == "hit":
                    target_id = message.get("target")
                    target = joined_room.players.get(target_id) if isinstance(target_id, str) else None
                    distance = ((target.x - player.x) ** 2 + (target.z - player.z) ** 2) ** 0.5 if target else 0
                    now = time.monotonic()
                    if (
                        target
                        and target_id != player_id
                        and target.team != player.team
                        and target.health > 0
                        and distance < 80
                        and now - player.last_hit_at >= 0.18
                    ):
                        player.last_hit_at = now
                        target.health = max(0, target.health - 34)
                        await broadcast(joined_room)
                elif message_type == "objective":
                    action = message.get("action")
                    distance = ((player.x - 15.0) ** 2 + player.z**2) ** 0.5
                    if distance < 4.0 and action == "plant" and player.team == "T" and not joined_room.bomb_expires_at:
                        joined_room.bomb_expires_at = time.monotonic() + 40.0
                        joined_room.round_result = ""
                        await broadcast(joined_room)
                    elif distance < 4.0 and action == "defuse" and player.team == "CT" and joined_room.bomb_expires_at:
                        joined_room.bomb_expires_at = 0.0
                        joined_room.round_result = "defused"
                        await broadcast(joined_room)
                elif message_type == "round_reset":
                    joined_room.bomb_expires_at = 0.0
                    joined_room.round_result = ""
                    for participant in joined_room.players.values():
                        participant.health = 100
                        same_team = sum(
                            other.team == participant.team
                            for other in joined_room.players.values()
                            if other.player_id != participant.player_id
                        )
                        participant.x = -18.0 if participant.team == "T" else 18.0
                        participant.z = (same_team - 2) * 1.4
                    await broadcast(joined_room)
                else:
                    await error_and_close(websocket, "Unknown message type")
                    return
    except ConnectionClosed:
        pass
    finally:
        if joined_room is not None and player_id:
            async with joined_room.lock:
                joined_room.players.pop(player_id, None)
                if joined_room.players:
                    await broadcast(joined_room)
                else:
                    rooms.pop(room_code, None)


async def main() -> None:
    port = int(os.environ.get("PORT", "8765"))
    async with serve(
        handle_client,
        "0.0.0.0",
        port,
        max_size=MAX_MESSAGE_BYTES,
        ping_interval=20,
        ping_timeout=20,
        process_request=health_check,
    ):
        print(f"Strikezone WebSocket server listening on 0.0.0.0:{port}", flush=True)
        await asyncio.Future()


if __name__ == "__main__":
    asyncio.run(main())
