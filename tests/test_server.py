import asyncio
import json
import unittest

from websockets.asyncio.client import connect
from websockets.asyncio.server import serve

from server.main import handle_client


async def receive_type(websocket, expected_type):
    while True:
        message = json.loads(await asyncio.wait_for(websocket.recv(), timeout=2))
        if message["type"] == expected_type:
            return message


class MultiplayerServerTests(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.server = await serve(handle_client, "127.0.0.1", 0)
        self.port = self.server.sockets[0].getsockname()[1]
        self.url = f"ws://127.0.0.1:{self.port}"
        self.clients = []

    async def asyncTearDown(self):
        for client in self.clients:
            await client.close()
        self.server.close()
        await self.server.wait_closed()

    async def join(self, name, team):
        client = await connect(self.url)
        self.clients.append(client)
        await client.send(json.dumps({
            "type": "join",
            "room": "test-room",
            "name": name,
            "team": team,
        }))
        welcome = await receive_type(client, "welcome")
        return client, welcome

    async def test_players_share_room_state_and_enemy_hits(self):
        first, first_welcome = await self.join("Alpha", "T")
        second, second_welcome = await self.join("Bravo", "CT")
        first_id = first_welcome["id"]
        second_id = second_welcome["id"]

        await receive_type(first, "state")
        await receive_type(second, "state")
        await first.send(json.dumps({"type": "state", "x": 14, "z": 0, "yaw": 0.4}))

        first_state = await receive_type(first, "state")
        while not any(player["id"] == first_id and player["x"] == 14 for player in first_state["players"]):
            first_state = await receive_type(first, "state")
        await receive_type(second, "state")
        first_player = next(player for player in first_state["players"] if player["id"] == first_id)
        self.assertEqual(first_player["x"], 14)
        self.assertEqual(first_player["z"], 0)

        await first.send(json.dumps({"type": "hit", "target": second_id}))
        updated_state = await receive_type(first, "state")
        damaged_player = next(player for player in updated_state["players"] if player["id"] == second_id)
        self.assertEqual(damaged_player["health"], 66)
        await receive_type(second, "state")

        await first.send(json.dumps({"type": "objective", "action": "plant"}))
        planted_state = await receive_type(first, "state")
        self.assertTrue(planted_state["bomb_planted"])
        await receive_type(second, "state")
        await second.send(json.dumps({"type": "state", "x": 15, "z": 0, "yaw": 0}))
        await receive_type(first, "state")
        await receive_type(second, "state")
        await second.send(json.dumps({"type": "objective", "action": "defuse"}))
        defused_state = await receive_type(first, "state")
        self.assertFalse(defused_state["bomb_planted"])
        self.assertEqual(defused_state["round_result"], "defused")
        await receive_type(second, "state")
