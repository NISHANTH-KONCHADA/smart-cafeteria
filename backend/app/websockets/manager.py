from fastapi import WebSocket
from typing import List, Dict
import json

class ConnectionManager:
    """
    Manages WebSocket connections for different channels (e.g., 'orders', 'queue').
    Handles connection, disconnection, and broadcasting messages to all clients in a channel.
    """
    def __init__(self):
        self.active_connections: Dict[str, List[WebSocket]] = {
            "orders": [], # Connection pool for order updates
            "queue": []   # Connection pool for queue status
        }
    
    async def connect(self, websocket: WebSocket, channel: str):
        """
        Accept a new WebSocket connection and add it to the specified channel.

        Args:
            websocket (WebSocket): The WebSocket instance.
            channel (str): The channel name (e.g., 'queue').
        """
        await websocket.accept()
        if channel in self.active_connections:
            self.active_connections[channel].append(websocket)
            print(f"🔌 Manager: Added connection to '{channel}'. Total: {len(self.active_connections[channel])}")

    def disconnect(self, websocket: WebSocket, channel: str):
        """
        Remove a WebSocket connection from a channel.

        Args:
            websocket (WebSocket): The WebSocket instance to remove.
            channel (str): The channel name.
        """
        if channel in self.active_connections:
            if websocket in self.active_connections[channel]:
                self.active_connections[channel].remove(websocket)
                print(f"🔌 Manager: Removed connection from '{channel}'. Total: {len(self.active_connections[channel])}")

    async def broadcast(self, message: dict, channel: str):
        """
        Send a JSON message to all active connections in a specific channel.

        Args:
            message (dict): The message data to send.
            channel (str): The target channel name.
        """
        if channel in self.active_connections:
            connections = self.active_connections[channel]
            print(f"📢 Manager: Broadcasting to {len(connections)} clients on '{channel}'")
            disconnected = []
            for connection in connections:
                try:
                    await connection.send_json(message)
                except Exception as e:
                    print(f"⚠️ Manager: Broadcast error: {e}")
                    disconnected.append(connection)
            
            # Remove disconnected clients
            for conn in disconnected:
                self.disconnect(conn, channel)


manager = ConnectionManager()