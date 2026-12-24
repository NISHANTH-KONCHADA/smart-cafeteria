"""
Smart Cafeteria — SYNC Bulk Historical Data Generator (psycopg2)
Period: 2024-02-22 → 2026-02-22  (2 years)

Uses synchronous psycopg2 with executemany() + COPY-like bulk inserts.
This is much faster than async for remote Supabase because it avoids
thousands of individual network round-trips.
"""

import random
import sys
import os
from datetime import datetime, timedelta, time, date

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import psycopg2
import psycopg2.extras

from app.config import settings

# ── Convert asyncpg URL → psycopg2 DSN ─────────────────────────
def make_dsn(url: str) -> str:
    # postgresql+asyncpg://user:pass@host:port/db  →  psycopg2 DSN
    url = url.replace("postgresql+asyncpg://", "")
    # Supabase usually has ?... at end — strip
    url = url.split("?")[0]
    user_pass, rest = url.split("@", 1)
    user, password   = user_pass.split(":", 1)
    host_port_db     = rest
    if "/" in host_port_db:
        host_port, db = host_port_db.rsplit("/", 1)
    else:
        host_port, db = host_port_db, "postgres"
    if ":" in host_port:
        host, port = host_port.rsplit(":", 1)
    else:
        host, port = host_port, "5432"
    return f"host={host} port={port} dbname={db} user={user} password={password} sslmode=require"

# ── Config ───────────────────────────────────────────────────────
START_DATE   = date(2024, 2, 22)
END_DATE     = date(2026, 2, 22)
TOTAL_DAYS   = (END_DATE - START_DATE).days
NUM_STUDENTS = 120

SLOTS_TPL = [                           # (start, end, capacity, key)
    (time(8,  0), time(9, 30),  60, "BK"),
    (time(12, 0), time(14, 0), 120, "LN"),
    (time(16, 0), time(17,30),  80, "SN"),
    (time(19, 0), time(21, 0),  70, "DN"),
]

ITEM_W = {
    "Chicken 65":              (0, 8, 3,10), "Chicken Fried Rice":   (0,12, 1,10),
    "Butter Naan":             (0,10, 0,12), "Butter Rotti":         (0, 9, 0,10),
    "Chicken Pizza":           (0, 5, 3, 7), "Naan":                 (0, 8, 0,10),
    "Rotti":                   (0, 8, 0, 9), "Tandoori Chicken Full":(0, 2, 0, 3),
    "Tandoori Chicken Half":   (0, 4, 0, 6), "Tandoori Chicken Quatar":(0,5,0,7),
    "Boiled Egg":              (6, 4, 2, 3), "Chettinadu Roast":     (0, 5, 0, 7),
    "Chicken Sandwich":        (3, 6, 4, 5), "Double Omlette":       (8, 3, 2, 3),
    "Egg Roast":               (5, 4, 1, 5), "Ghee Roast":           (5, 4, 1, 4),
    "Masala Roast":            (4, 4, 1, 5), "Parotta (1)":          (3,10, 2,12),
    "Plain Roast":             (4, 3, 1, 4), "Single Omlette":       (7, 2, 2, 2),
    "Veg sandwich":            (4, 4, 5, 3), "Channa Masala":        (3, 7, 2, 6),
    "Chicken Curry":           (0,10, 1, 9), "Egg Roast Gravy":      (4, 6, 1, 6),
    "Fish Curry":              (0, 7, 1, 8), "Green Peas Masala":    (2, 6, 1, 5),
    "Brownie":                 (2, 2, 8, 3), "Choco Pastry":         (2, 2, 8, 3),
    "Choco Roll":              (2, 2,10, 4), "Cookies":              (3, 1, 8, 2),
    "Cool Ice Cake":           (0, 3, 7, 3), "Cream Bun":            (4, 3, 9, 4),
    "Honey Cake":              (2, 2, 8, 3), "Sweet Roll":           (3, 2, 9, 3),
    "Viva Roll":               (2, 2, 8, 3), "Hot Milk":             (10,2, 1, 2),
    "Tata Coffee":             (12,5, 4, 6), "Tata Tea":             (12,4, 4, 5),
    "Badam Milk":              ( 7,3, 3, 3), "Butter Milk":          ( 2,8, 3, 5),
    "Grape Juice":             ( 1,6, 5, 4), "Lime Juice":           ( 1,7, 5, 5),
    "Mango Juice":             ( 1,6, 5, 4), "Mixed Fruit Juice":    ( 1,5, 5, 4),
    "Musk Melon Juice":        ( 1,5, 4, 3), "Papaya Juice":         ( 1,4, 4, 3),
    "Paper Boat Coconut Water":( 1,7, 5, 4), "Pista Milk":           ( 5,3, 3, 3),
    "Rose Milk":               ( 4,5, 4, 4), "Water Melon":          ( 1,6, 5, 3),
    "Baskin Robbins Butter Scotch":(0,3,7,5),"Baskin Robbins Chocolate":(0,3,7,5),
    "Black Current Cone":      (0, 4, 8, 5), "Butterscotch Cone":    (0, 4, 8, 5),
    "Choco Fudge Cake Baskin Robbins":(0,2,6,4),"Chocobar Stick":    (0, 3, 7, 5),
    "Cookies N Cream Baskin Robbins":(0,2,5,4),"Hazelnut Baskin Robbins (Stick)":(0,2,4,3),
    "Pall ice":                (0, 5, 8, 4), "Strawberry Cone":      (0, 4, 8, 5),
    "Triple Chocolate":        (0, 3, 6, 4), "Triplebar Stick":      (0, 2, 4, 3),
}
SIDX = {"BK":0,"LN":1,"SN":2,"DN":3}

def day_type(d: date) -> str:
    if d.weekday()==6: return "HOLIDAY"
    m,dy=d.month,d.day
    if (m,dy) in {(1,14),(1,15),(1,16),(1,26),(4,14),(8,15),(10,2),(12,25),(12,24),(12,31),(1,1)}: return "HOLIDAY"
    if m==10 and 20<=dy<=26: return "HOLIDAY"
    if m==11 and 1<=dy<=3:   return "HOLIDAY"
    if m==12 and 22<=dy<=30: return "HOLIDAY"
    if m in (4,5) and dy<=15: return "EXAM_WEEK"
    if m==11 and dy>=20:      return "EXAM_WEEK"
    if m==12 and dy<=18:      return "EXAM_WEEK"
    if m==2  and dy>=20:      return "EXAM_WEEK"
    if m==8  and dy>=20:      return "EXAM_WEEK"
    if m==2  and 10<=dy<=12:  return "FEST_DAY"
    if m==9  and 20<=dy<=22:  return "FEST_DAY"
    return "REGULAR"

def footfall(d: date) -> float:
    b = {"HOLIDAY":0.10,"REGULAR":1.00,"EXAM_WEEK":1.20,"FEST_DAY":1.80}.get(day_type(d),1.0)
    if d.weekday()==5: b*=0.65
    return b

def bev_boost(d: date, name: str) -> float:
    m=d.month
    cold = any(k in name for k in ["Juice","Melon","Coconut","Lime","Butter Milk","Ice","Cone","Stick","Baskin","Pall","Rose Milk"])
    hot  = any(k in name for k in ["Coffee","Tea","Hot Milk","Badam","Pista"])
    if m in (3,4,5):   return 2.2 if cold else (0.6 if hot else 1.0)
    if m in (10,11,12):return 1.8 if hot else (0.5 if cold else 1.0)
    if m in (1,2):     return 1.5 if hot else (0.7 if cold else 1.0)
    return 1.0


def run():
    dsn = make_dsn(settings.DATABASE_URL)
    print("="*62)
    print("  Smart Cafeteria — Sync Bulk Historical Data Generator")
    print(f"  {START_DATE}  →  {END_DATE}  ({TOTAL_DAYS} days)")
    print("="*62)

    conn = psycopg2.connect(dsn)
    conn.autocommit = False
    cur  = conn.cursor()

    # ── 1  Menu items ─────────────────────────────────────────────
    cur.execute("SELECT id, name, price, category FROM menu_items ORDER BY id")
    rows = cur.fetchall()
    if not rows:
        print("❌ No menu items! Run scripts/update_menu.py first."); return
    items = [{"id":r[0],"name":r[1],"price":float(r[2]),"cat":r[3]} for r in rows]
    print(f"\n[1/5] Menu items : {len(items)}")

    # ── 2  Students ───────────────────────────────────────────────
    cur.execute("SELECT id FROM students WHERE email LIKE 'hdata_%@cb.amrita.edu'")
    student_ids = [r[0] for r in cur.fetchall()]
    first_names = ["Arun","Priya","Karthik","Divya","Rahul","Sneha","Vikram","Ananya",
                   "Suresh","Kavitha","Ajay","Meena","Ravi","Pooja","Sanjay","Lakshmi",
                   "Deepak","Nithya","Arjun","Swetha","Harish","Sowmya","Naveen","Pavithra"]
    if len(student_ids) < NUM_STUDENTS:
        new_rows=[]
        for i in range(len(student_ids), NUM_STUDENTS):
            new_rows.append((
                f"{random.choice(first_names)} S{i}",
                f"hdata_{i:04d}@cb.amrita.edu",
                f"CB.SC.U4CSE23H{i+1:05d}",
                True
            ))
        psycopg2.extras.execute_values(cur,
            "INSERT INTO students (name,email,register_no,is_active) VALUES %s ON CONFLICT (email) DO NOTHING",
            new_rows)
        conn.commit()
        cur.execute("SELECT id FROM students WHERE email LIKE 'hdata_%@cb.amrita.edu'")
        student_ids = [r[0] for r in cur.fetchall()]
    print(f"[2/5] Students   : {len(student_ids)}")

    # ── 3  Clear old data ─────────────────────────────────────────
    print("[3/5] Clearing old generated data ...")
    sd = START_DATE.isoformat()
    cur.execute(f"DELETE FROM tokens WHERE order_id IN (SELECT id FROM orders WHERE created_at::date >= '{sd}')")
    cur.execute(f"DELETE FROM order_items WHERE order_id IN (SELECT id FROM orders WHERE created_at::date >= '{sd}')")
    cur.execute(f"DELETE FROM orders WHERE created_at::date >= '{sd}'")
    cur.execute(f"DELETE FROM slots  WHERE date >= '{sd}'")
    conn.commit()
    print("[3/5] Cleared ✅")

    # ── 4  Day-by-day ─────────────────────────────────────────────
    print(f"[4/5] Generating {TOTAL_DAYS} days...\n")
    tok_n = 300000
    tot_o = 0; tot_oi = 0

    for day_off in range(TOTAL_DAYS):
        cur_d  = START_DATE + timedelta(days=day_off)
        ff     = footfall(cur_d)
        dt     = day_type(cur_d)

        if ff < 0.12 and random.random() < 0.85:
            continue

        if day_off % 25 == 0:
            print(f"  [{day_off/TOTAL_DAYS*100:5.1f}%] {cur_d}  {dt:<12}  x{ff:.2f}  orders={tot_o:,}")

        # ------ Insert 4 slots for this day ----------------------
        slot_rows = []
        for (st, et, cap, sk) in SLOTS_TPL:
            adj = int(cap*(0.65 if cur_d.weekday()==5 and sk in ("BK","DN") else 1))
            slot_rows.append((cur_d, st, et, adj))

        slot_records = psycopg2.extras.execute_values(cur,
            "INSERT INTO slots (date,start_time,end_time,capacity) VALUES %s RETURNING id, start_time",
            slot_rows, fetch=True)
        # slot_records is [(id, start_time), ...]
        conn.commit()

        def sk_for(st):
            h = st.hour if hasattr(st, 'hour') else int(str(st).split(":")[0])
            return {8:"BK",12:"LN",16:"SN",19:"DN"}.get(h,"DN")

        # ------ Bulk-prepare all order rows for this day ---------
        all_order_rows = []     # (slot_id, stu_id, otype, n_ppl, status, pay_id, 0.0, created_at, _meta)
        for (slot_id, slot_start) in slot_records:
            sk     = sk_for(slot_start)
            sidx_v = SIDX[sk]
            base_n = {"BK":18,"LN":55,"SN":28,"DN":30}[sk]
            cap_l  = {"BK":60,"LN":120,"SN":80,"DN":70}[sk]
            num_o  = max(1, min(int(base_n*ff*random.gauss(1.0,0.08)), cap_l))
            online_p = 0.40 + 0.35*(day_off/TOTAL_DAYS)

            st_h = slot_start.hour if hasattr(slot_start,'hour') else int(str(slot_start).split(":")[0])
            base_time = datetime.combine(cur_d, time(st_h, 0))

            for o_idx in range(num_o):
                is_online = random.random() < online_p
                stu_id    = random.choice(student_ids) if is_online else None
                rnd       = random.random()
                status    = "COMPLETED" if rnd<0.88 else ("CANCELLED" if rnd<0.94 else "PAID")
                n_ppl     = random.choices([1,2,3,4,5],weights=[50,28,12,7,3])[0]
                order_dt  = base_time + timedelta(minutes=random.randint(-20,80))
                pay_id    = None
                if is_online and status in ("COMPLETED","PAID"):
                    pay_id = f"PAY{cur_d.strftime('%y%m%d')}{tok_n}{random.randint(10,99)}"

                all_order_rows.append((
                    slot_id, stu_id, "ONLINE" if is_online else "WALK_IN",
                    n_ppl, status, pay_id, 0.0, order_dt,
                    sidx_v, dt, o_idx, cur_d   # meta — not inserted
                ))
                tok_n += 1

        if not all_order_rows:
            continue

        # ------ Bulk insert orders, get IDs ----------------------
        insert_vals = [(r[0],r[1],r[2],r[3],r[4],r[5],r[6],r[7]) for r in all_order_rows]
        inserted = psycopg2.extras.execute_values(cur, """
            INSERT INTO orders
              (slot_id,student_id,order_type,number_of_people,status,payment_id,total_amount,created_at)
            VALUES %s RETURNING id, status, created_at
        """, insert_vals, fetch=True)
        # inserted is [(order_id, status, created_at), ...]
        conn.commit()
        tot_o += len(inserted) if inserted else 0

        # ------ Build order_items + tokens rows ------------------
        oi_rows    = []
        tok_rows   = []
        amt_updates = []

        for i, (order_id, status_str, created_at_val) in enumerate(inserted):
            meta_sidx, meta_dt, o_idx_v, meta_cur = all_order_rows[i][8:]

            # Item pool for this slot / day
            pool, wts = [], []
            for it in items:
                prof = ITEM_W.get(it["name"])
                w    = float(prof[meta_sidx]) if prof else 1.0
                if w==0: continue
                w *= bev_boost(meta_cur, it["name"])
                if meta_dt=="EXAM_WEEK":
                    if it["cat"]=="SNACKS":    w*=1.4
                    if it["cat"]=="BEVERAGES": w*=1.3
                if meta_dt=="FEST_DAY":
                    if it["cat"]=="SNACKS":    w*=1.8
                    if "Cone" in it["name"]:   w*=2.0
                pool.append(it); wts.append(w)
            if not pool: pool,wts=items,[1.0]*len(items)
            tw=sum(wts); wts=[ww/tw for ww in wts]

            n_it  = random.choices([1,2,3,4],weights=[40,35,18,7])[0]
            chosen= random.choices(pool,weights=wts,k=min(n_it,len(pool)))
            seen=set(); uc=[]
            for c in chosen:
                if c["id"] not in seen: seen.add(c["id"]); uc.append(c)

            total_amt=0.0
            for it in uc:
                qty=random.choices([1,2,3],weights=[65,28,7])[0]
                pr =it["price"]
                total_amt+=pr*qty
                oi_rows.append((order_id, it["id"], qty, pr, status_str=="COMPLETED"))

            amt_updates.append((round(total_amt,2), order_id))
            tot_oi += len(uc)

            # Token
            odt = created_at_val if isinstance(created_at_val, datetime) else datetime.fromisoformat(str(created_at_val))
            if status_str=="CANCELLED":
                ts,arr,srv="CANCELLED",None,None
            elif status_str=="COMPLETED":
                if random.random()<0.05:
                    ts,arr,srv="NO_SHOW",None,None
                else:
                    ts="SERVED"
                    arr=odt+timedelta(minutes=random.randint(5,40))
                    srv=arr+timedelta(minutes=max(2,3+o_idx_v*0.25+random.gauss(0,3)))
            else:
                ts="ARRIVED"
                arr=odt+timedelta(minutes=random.randint(5,20))
                srv=None
            tok_rows.append((f"T-{tok_n:07d}", order_id, ts,
                             random.choices([5,10,30],weights=[20,50,30])[0],
                             arr, srv, odt))
            tok_n+=1

        # ------ Bulk insert order items -------------------------
        if oi_rows:
            psycopg2.extras.execute_values(cur,
                "INSERT INTO order_items (order_id,menu_item_id,quantity,price_at_order,is_served) VALUES %s",
                oi_rows)

        # ------ Bulk update amounts -----------------------------
        psycopg2.extras.execute_values(cur,
            "UPDATE orders SET total_amount=data.amt FROM (VALUES %s) AS data(amt,id) WHERE orders.id=data.id",
            amt_updates)

        # ------ Bulk insert tokens ------------------------------
        if tok_rows:
            psycopg2.extras.execute_values(cur,
                "INSERT INTO tokens (token_number,order_id,status,dining_duration,arrival_time,served_time,created_at) VALUES %s",
                tok_rows)

        conn.commit()

    # ── 5  Final counts ───────────────────────────────────────────
    print(f"\n[5/5] Final counts...")
    cur.execute("SELECT COUNT(*) FROM slots");       sc=cur.fetchone()[0]
    cur.execute("SELECT COUNT(*) FROM orders");      oc=cur.fetchone()[0]
    cur.execute("SELECT COUNT(*) FROM order_items"); ic=cur.fetchone()[0]
    cur.execute("SELECT COUNT(*) FROM tokens");      tc=cur.fetchone()[0]
    cur.close(); conn.close()

    print("\n"+"="*62)
    print("  ✅  GENERATION COMPLETE")
    print("="*62)
    print(f"  Slots       : {sc:,}")
    print(f"  Orders      : {oc:,}")
    print(f"  Order Items : {ic:,}")
    print(f"  Tokens      : {tc:,}")
    print(f"  Students    : {len(student_ids)}")
    print(f"  Menu Items  : {len(items)}")
    print("="*62)
    print("\n  ✅ Ready to train ML models!\n")


if __name__ == "__main__":
    run()
