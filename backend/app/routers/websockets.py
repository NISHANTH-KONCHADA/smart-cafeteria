from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from app.websockets.manager import manager

router = APIRouter(prefix="/ws", tags=["websockets"])

@router.websocket("/queue")
async def websocket_endpoint(websocket: WebSocket):
    """
    WebSocket endpoint for real-time queue updates.

    Clients connecting to this endpoint will receive broadcasts about queue status changes.

    Args:
        websocket (WebSocket): The WebSocket connection.
    """
    await manager.connect(websocket, "queue")
    print(f"✅ WS: Client connected to Queue")
    try:
        while True:
            # Maintain active connection; handle incoming text to prevent premature closure
            await websocket.receive_text()
    except WebSocketDisconnect:
        manager.disconnect(websocket, "queue")
