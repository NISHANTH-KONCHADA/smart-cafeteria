import urllib.request
import json
import socket

def test_endpoints():
    base_url = "http://127.0.0.1:8000"
    endpoints = [
        "/analytics/slot-crowd?target_date=2026-02-24",
        "/analytics/demand-forecast?target_date=2026-02-24",
        "/analytics/accuracy?days=7"
    ]
    
    print("-" * 50)
    for endpoint in endpoints:
        url = base_url + endpoint
        print(f"Testing {endpoint}...")
        try:
            with urllib.request.urlopen(url, timeout=30) as response:

                status = response.getcode()
                data = json.loads(response.read().decode())
                print(f"  Status: {status} OK")
                if "slot-crowd" in endpoint:
                    for s in data.get("slots", [])[:2]:
                        print(f"    {s['slot_label']}: {s['crowd_emoji']} {s['crowd_level']}, Wait: {s['expected_wait_mins']}m")
                elif "demand-forecast" in endpoint:
                    print(f"    Total Pred: {data.get('total_predicted_orders')}")
                elif "accuracy" in endpoint:
                    print(f"    Overall: {data.get('overall_accuracy_pct')}%")
        except Exception as e:
            print(f"  FAILED: {e}")
    print("-" * 50)

if __name__ == "__main__":
    test_endpoints()
