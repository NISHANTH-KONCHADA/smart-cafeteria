"""
Integration Tests — API Endpoint Testing
Tests the actual FastAPI routes using httpx AsyncClient.
Verifies endpoint availability, input validation, CORS config, and error handling.
No logic changes — purely additive tests.
"""

import pytest
import pytest_asyncio
from httpx import AsyncClient, ASGITransport
from app.main import app


@pytest_asyncio.fixture
async def client():
    """Async test client for FastAPI"""
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as ac:
        yield ac


# ─── Health Check ───────────────────────────────────────────────

class TestHealthEndpoint:
    """Integration test: Verify the health check endpoint works"""

    @pytest.mark.asyncio
    async def test_health_returns_ok(self, client):
        """Health endpoint should return 200 with status OK"""
        response = await client.get("/")
        assert response.status_code == 200
        data = response.json()
        assert data["status"] == "OK"

    @pytest.mark.asyncio
    async def test_health_json_format(self, client):
        """Health endpoint should return JSON content type"""
        response = await client.get("/")
        assert response.headers["content-type"] == "application/json"


# ─── Authentication Validation ────────────────────────────────

class TestAuthEndpoints:
    """Integration tests for authentication API endpoint validation"""

    @pytest.mark.asyncio
    async def test_admin_login_returns_validation_error_with_wrong_schema(self, client):
        """Admin login with wrong field names should return 422"""
        response = await client.post("/auth/admin/login", json={
            "username": "wrong",        # API expects 'email', not 'username'
            "password": "wrong_pass"
        })
        assert response.status_code == 422  # Validation error

    @pytest.mark.asyncio
    async def test_admin_login_with_empty_body_returns_422(self, client):
        """Admin login with empty body should return 422"""
        response = await client.post("/auth/admin/login", json={})
        assert response.status_code == 422

    @pytest.mark.asyncio
    async def test_login_missing_fields_returns_422(self, client):
        """Student login with missing fields should return 422"""
        response = await client.post("/auth/login", json={
            "email": "test@cb.students.amrita.edu"
            # Missing: password
        })
        assert response.status_code == 422

    @pytest.mark.asyncio
    async def test_send_otp_with_invalid_email_format(self, client):
        """Send OTP with non-amrita email should fail"""
        response = await client.post("/auth/send-otp", json={
            "email": "test@gmail.com",
            "purpose": "registration"
        })
        # Should reject non-amrita email
        assert response.status_code in [400, 422]


# ─── Menu API Validation ──────────────────────────────────────

class TestMenuEndpoints:
    """Integration tests for menu API endpoint validation"""

    @pytest.mark.asyncio
    async def test_create_menu_missing_fields(self, client):
        """Creating menu item with missing required fields should return 422"""
        response = await client.post("/menu", json={
            "name": "Incomplete Item"
            # Missing: price, category, etc.
        })
        assert response.status_code == 422

    @pytest.mark.asyncio
    async def test_create_menu_invalid_price(self, client):
        """Creating menu item with invalid price type should return 422"""
        response = await client.post("/menu", json={
            "name": "Bad Item",
            "price": "not_a_number",
            "category": "SNACKS"
        })
        assert response.status_code == 422


# ─── Slots API Validation ─────────────────────────────────────

class TestSlotEndpoints:
    """Integration tests for slot management API validation"""

    @pytest.mark.asyncio
    async def test_create_slot_missing_fields(self, client):
        """Creating slot with missing required fields should return 422"""
        response = await client.post("/slots", json={
            "start_time": "17:00:00"
            # Missing: end_time, capacity, date
        })
        assert response.status_code == 422


# ─── CORS Middleware ───────────────────────────────────────────

class TestCORSMiddleware:
    """Integration test: Verify CORS is correctly configured"""

    @pytest.mark.asyncio
    async def test_cors_headers_for_firebase_origin(self, client):
        """CORS should allow the Firebase admin dashboard origin"""
        response = await client.options(
            "/",
            headers={
                "Origin": "https://amrita-canteen-a441b.web.app",
                "Access-Control-Request-Method": "GET",
            }
        )
        assert response.status_code == 200

    @pytest.mark.asyncio
    async def test_cors_allows_localhost(self, client):
        """CORS should allow localhost for development"""
        response = await client.options(
            "/",
            headers={
                "Origin": "http://localhost:5173",
                "Access-Control-Request-Method": "GET",
            }
        )
        assert response.status_code == 200


# ─── Route Existence ──────────────────────────────────────────

class TestRouteExistence:
    """Integration test: Verify all expected API routes are registered"""

    @pytest.mark.asyncio
    async def test_auth_routes_exist(self, client):
        """Auth routes should not return 404"""
        routes = ["/auth/admin/login", "/auth/login", "/auth/send-otp"]
        for route in routes:
            response = await client.post(route, json={})
            assert response.status_code != 404, f"Route {route} returned 404"

    @pytest.mark.asyncio
    async def test_menu_route_exists(self, client):
        """Menu POST route should not return 404"""
        response = await client.post("/menu", json={})
        assert response.status_code != 404

    @pytest.mark.asyncio
    async def test_slots_route_exists(self, client):
        """Slots POST route should not return 404"""
        response = await client.post("/slots", json={})
        assert response.status_code != 404
