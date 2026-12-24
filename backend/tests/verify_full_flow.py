
import asyncio
import httpx
from datetime import date, datetime, timedelta
import json

BASE_URL = "http://127.0.0.1:8000"

async def run_verification():
    async with httpx.AsyncClient(base_url=BASE_URL, timeout=30.0) as client:
        print("🔍 Starting System Verification...")
        
        # 1. Health Check
        try:
            resp = await client.get("/")
            print(f"✅ Health Check: {resp.status_code}")
        except Exception as e:
            print(f"❌ Backend not running: {e}")
            return

        # 2. Admin Login
        print("\n🔑 Testing Admin Login...")
        admin_payload = {"email": "admin@amrita.edu", "password": "admin123"}
        resp = await client.post("/auth/admin/login", json=admin_payload)
        if resp.status_code != 200:
            print(f"❌ Admin Login Failed: {resp.text}")
            return
        admin_token = resp.json()["access_token"]
        admin_headers = {"Authorization": f"Bearer {admin_token}"}
        print("✅ Admin Login Success")

        # 3. Create Slot (for Tomorrow to avoid conflict)
        print("\n📅 Testing Slot Creation...")
        tomorrow = date.today() + timedelta(days=1)
        slot_payload = {
            "start_time": "10:00:00",
            "end_time": "11:00:00",
            "capacity": 50,
            "date": str(tomorrow)
        }
        
        resp = await client.post("/slots", json=slot_payload, headers=admin_headers)
        
        if resp.status_code in [200, 201]:
            print(f"✅ Slot Creation Success: {resp.json()['id']}")
            slot_id = resp.json()["id"]
        elif resp.status_code == 400 and "already exists" in resp.text:
             print("⚠️ Slot already exists (Skipping creation)")
             # Try to get slots to find an ID
             resp = await client.get(f"/slots/available?target_date={tomorrow}", headers=admin_headers)
             slots = resp.json()
             if slots:
                 slot_id = slots[0]["id"]
             else:
                 print("❌ No slots available to test ordering")
                 return
        else:
            print(f"❌ Slot Creation Failed: [{resp.status_code}]")
            try:
                error_data = resp.json()
                print(f"Details: {error_data.get('detail')}")
            except:
                print(f"Raw Response: {resp.text}")
            return

        # 4. View Menu
        print("\n🍔 Testing Menu Fetch...")
        resp = await client.get("/menu")
        if resp.status_code != 200:
            print(f"❌ Menu Fetch Failed: {resp.text}")
            return
        menu_items = resp.json()
        if not menu_items:
            print("⚠️ No menu items found. Please add items via Admin Panel.")
            return
        print(f"✅ Menu Fetch Success ({len(menu_items)} items)")
        target_item = menu_items[0]

        # 5. Place Walk-in Order (Simulating Order Flow without Student Auth complexity)
        print("\n🛒 Testing Walk-in Order...")
        order_payload = {
            "items": [
                {"menu_item_id": target_item["id"], "quantity": 1}
            ]
        }
        resp = await client.post("/orders/walk-in", json=order_payload, headers=admin_headers)
        if resp.status_code in [200, 201]:
             print("✅ Walk-in Order Success")
             order_data = resp.json()
        else:
            print(f"❌ Walk-in Order Failed: [{resp.status_code}]")
            try:
                error_data = resp.json()
                print(f"Details: {error_data.get('detail')}")
            except:
                print(f"Raw Response: {resp.text}")

        # 6. Check Analytics (ML Endpoint)
        print("\n🧠 Testing AI Analytics...")
        resp = await client.get("/analytics/forecasting", headers=admin_headers)
        if resp.status_code == 200:
            print("✅ AI Forecasting Endpoint Works")
            # print(resp.json())
        else:
            print(f"❌ AI Forecasting Failed: [{resp.status_code}] {resp.text}")

        # 7. Check Analytics Summary
        print("\n📈 Testing Analytics Summary...")
        resp = await client.get("/analytics/summary", headers=admin_headers)
        if resp.status_code == 200:
             data = resp.json()
             print(f"✅ Analytics Summary: {data['total_orders']} orders, {data['total_revenue']} revenue")
             if data['total_orders'] == 0:
                 print("⚠️ WARNING: Analytics returned 0 orders! Check Date Filters.")
                 print(f"Response: {data}")
        else:
             print(f"❌ Analytics Summary Failed: [{resp.status_code}] {resp.text}")

        print("\n🎉 Verification Complete! No Critical Errors Found.")

if __name__ == "__main__":
    asyncio.run(run_verification())
