"""
Script de Seed Data - Beteele SAAS
Lee los 7 archivos Excel y genera SQL INSERT para importar a Supabase.

Ejecución:
  python supabase/seed_from_excel.py

Requiere:
  pip install openpyxl

Genera:
  supabase/migrations/007_seed_data.sql
"""

import openpyxl
import warnings
import re
import uuid
from datetime import datetime, date, time

warnings.filterwarnings('ignore')

# ============================================================
# CONFIG
# ============================================================
BASE_DIR = '.'  # Run from project root (d:\IA\BTL)
OUTPUT_FILE = 'supabase/migrations/007_seed_data.sql'

# Default tenant
TENANT_ID = str(uuid.uuid4())

# ============================================================
# HELPERS
# ============================================================
def sql_str(val):
    """Escape a value for SQL insertion."""
    if val is None:
        return 'NULL'
    s = str(val).strip()
    if not s:
        return 'NULL'
    s = s.replace("'", "''")
    return f"'{s}'"

def sql_bool(val):
    if val is None:
        return 'NULL'
    s = str(val).strip().upper()
    return 'true' if s in ('SI', 'SÍ', 'YES', 'TRUE', '1') else 'false'

def sql_num(val):
    if val is None:
        return 'NULL'
    try:
        return str(float(val))
    except (ValueError, TypeError):
        return 'NULL'

def sql_int(val):
    if val is None:
        return 'NULL'
    try:
        return str(int(float(val)))
    except (ValueError, TypeError):
        return 'NULL'

def sql_date(val):
    if val is None:
        return 'NULL'
    if isinstance(val, datetime):
        return f"'{val.strftime('%Y-%m-%d')}'"
    if isinstance(val, date):
        return f"'{val.isoformat()}'"
    return 'NULL'

def sql_time(val_str):
    """Parse time from strings like '09:00 a 15:00 hrs.' -> entry, exit"""
    if not val_str:
        return 'NULL', 'NULL'
    s = str(val_str).strip().lower()
    # Remove 'hrs.' and similar
    s = re.sub(r'hrs\.?', '', s).strip()
    parts = re.split(r'\s+a\s+', s)
    if len(parts) == 2:
        entry = parts[0].strip()
        exit_t = parts[1].strip()
        # Normalize: add :00 if needed
        if len(entry) <= 5:
            entry = entry.replace('.', ':')
        if len(exit_t) <= 5:
            exit_t = exit_t.replace('.', ':')
        return f"'{entry}'", f"'{exit_t}'"
    return 'NULL', 'NULL'

def gen_uuid():
    return str(uuid.uuid4())

def parse_coords(coord_str):
    """Parse '19.3452938, -99.179517' -> (lat, lon)"""
    if not coord_str:
        return 'NULL', 'NULL'
    parts = str(coord_str).split(',')
    if len(parts) == 2:
        try:
            lat = float(parts[0].strip())
            lon = float(parts[1].strip())
            return str(lat), str(lon)
        except ValueError:
            pass
    return 'NULL', 'NULL'

def map_role(puesto):
    """Map Excel 'Puesto' to system role."""
    if not puesto:
        return 'DC'
    p = str(puesto).strip().upper()
    if 'SUPERVISOR' in p:
        return 'SUP'
    if 'COORDINAD' in p:
        return 'COORD'
    if 'ADMIN' in p:
        return 'ADMIN'
    return 'DC'

# ============================================================
# MAIN
# ============================================================
def main():
    sql_lines = []
    sql_lines.append("-- ============================================================")
    sql_lines.append("-- MIGRATION 007: Seed Data from Excel Files")
    sql_lines.append(f"-- Generated: {datetime.now().strftime('%Y-%m-%d %H:%M')}")
    sql_lines.append("-- ============================================================")
    sql_lines.append("")

    # --- TENANT ---
    sql_lines.append(f"-- Tenant ID: {TENANT_ID}")
    sql_lines.append(f"INSERT INTO tenants (id, name, config) VALUES ('{TENANT_ID}', 'Agencia ISDIN', ")
    sql_lines.append(f"  '{{\"bono_productividad\": \"tabla_estados\", \"bono_love\": \"tramos\"}}');")
    sql_lines.append("")

    # ============================================================
    # 1. SCHEDULE SHIFTS (Horarios San Pablo.xlsx)
    # ============================================================
    sql_lines.append("-- ============================================================")
    sql_lines.append("-- SCHEDULE SHIFTS (10 turnos)")
    sql_lines.append("-- ============================================================")
    wb = openpyxl.load_workbook(f'{BASE_DIR}/Horarios San pablo.xlsx', data_only=True)
    ws = wb.active
    shift_ids = {}  # code -> uuid

    for r in range(2, ws.max_row + 1):
        code = str(ws.cell(r, 1).value or '').strip()
        name = str(ws.cell(r, 2).value or '').strip()
        horario = str(ws.cell(r, 3).value or '').strip()

        if not code:
            continue

        sid = gen_uuid()
        shift_ids[code] = sid
        entry, exit_t = sql_time(horario)
        is_vacancy = 'true' if code == 'VC' else 'false'
        is_activation = 'true' if code == 'TC-A' else 'false'

        sql_lines.append(
            f"INSERT INTO schedule_shifts (id, tenant_id, code, name, entry_time, exit_time, is_vacancy, is_activation) "
            f"VALUES ('{sid}', '{TENANT_ID}', {sql_str(code)}, {sql_str(name)}, {entry}, {exit_t}, {is_vacancy}, {is_activation});"
        )
    sql_lines.append("")

    # ============================================================
    # 2. PRODUCT CATEGORIES + PRODUCTS (Catalogo_ISDIN.xlsx)
    # ============================================================
    sql_lines.append("-- ============================================================")
    sql_lines.append("-- PRODUCT CATEGORIES & PRODUCTS")
    sql_lines.append("-- ============================================================")
    wb = openpyxl.load_workbook(f'{BASE_DIR}/Catalogo_ISDIN_Nombres_Cortos.xlsx', data_only=True)
    ws = wb.active
    cat_ids = {}  # category_name -> uuid

    # First pass: collect categories
    for r in range(2, ws.max_row + 1):
        cat = str(ws.cell(r, 1).value or '').strip()
        if cat and cat not in cat_ids:
            cid = gen_uuid()
            cat_ids[cat] = cid
            sql_lines.append(
                f"INSERT INTO product_categories (id, tenant_id, name) VALUES ('{cid}', '{TENANT_ID}', {sql_str(cat)});"
            )
    sql_lines.append("")

    # Second pass: products
    for r in range(2, ws.max_row + 1):
        cat = str(ws.cell(r, 1).value or '').strip()
        sku = str(ws.cell(r, 2).value or '').strip()
        prod_name = str(ws.cell(r, 3).value or '').strip()
        short = str(ws.cell(r, 4).value or '').strip()
        top30 = str(ws.cell(r, 5).value or '').strip()

        if not sku or not prod_name:
            continue

        pid = gen_uuid()
        cid = cat_ids.get(cat, list(cat_ids.values())[0])
        sql_lines.append(
            f"INSERT INTO products (id, tenant_id, category_id, sku, name, short_name, is_top30) "
            f"VALUES ('{pid}', '{TENANT_ID}', '{cid}', {sql_str(sku)}, {sql_str(prod_name)}, {sql_str(short)}, {sql_bool(top30)});"
        )
    sql_lines.append("")

    # ============================================================
    # 3. MISSIONS (MISIONES_CON_NOMBRES_CORTOS.xlsx)
    # ============================================================
    sql_lines.append("-- ============================================================")
    sql_lines.append("-- MISSIONS (120 misiones)")
    sql_lines.append("-- ============================================================")
    wb = openpyxl.load_workbook(f'{BASE_DIR}/MISIONES_CON_NOMBRES_CORTOS (1).xlsx', data_only=True)
    ws = wb.active

    for r in range(2, ws.max_row + 1):
        code = str(ws.cell(r, 1).value or '').strip()
        weight = ws.cell(r, 2).value
        instruction = str(ws.cell(r, 3).value or '').strip()

        if not code:
            continue

        mid = gen_uuid()
        sql_lines.append(
            f"INSERT INTO missions (id, tenant_id, code, weight, instruction) "
            f"VALUES ('{mid}', '{TENANT_ID}', {sql_str(code)}, {sql_int(weight)}, {sql_str(instruction)});"
        )
    sql_lines.append("")

    # ============================================================
    # 4. CHAINS & ZONES (from PDV.xlsx unique values)
    # ============================================================
    sql_lines.append("-- ============================================================")
    sql_lines.append("-- CHAINS & ZONES")
    sql_lines.append("-- ============================================================")
    wb_pdv = openpyxl.load_workbook(f'{BASE_DIR}/PDV.xlsx', data_only=True)
    ws_pdv = wb_pdv.active
    chain_ids = {}  # name -> uuid
    zone_ids = {}   # name -> uuid

    for r in range(2, ws_pdv.max_row + 1):
        chain = str(ws_pdv.cell(r, 2).value or '').strip()
        zone = str(ws_pdv.cell(r, 9).value or '').strip()
        territory = str(ws_pdv.cell(r, 7).value or '').strip()

        if chain and chain not in chain_ids:
            cid = gen_uuid()
            chain_ids[chain] = cid
            tolerance = ws_pdv.cell(r, 12).value
            sql_lines.append(
                f"INSERT INTO chains (id, tenant_id, code, name, tolerance_minutes) "
                f"VALUES ('{cid}', '{TENANT_ID}', {sql_str(chain.replace(' ', '_').upper())}, {sql_str(chain)}, {sql_int(tolerance) if tolerance else 5});"
            )

        if zone and zone not in zone_ids:
            zid = gen_uuid()
            zone_ids[zone] = zid
            sql_lines.append(
                f"INSERT INTO zones (id, tenant_id, name, territory) "
                f"VALUES ('{zid}', '{TENANT_ID}', {sql_str(zone)}, {sql_str(territory)});"
            )
    sql_lines.append("")

    # ============================================================
    # 5. EMPLOYEES (BASE ACT 28 ENERO.xlsx + Supervisores from ROL)
    # ============================================================
    sql_lines.append("-- ============================================================")
    sql_lines.append("-- EMPLOYEES")
    sql_lines.append("-- ============================================================")
    wb_emp = openpyxl.load_workbook(f'{BASE_DIR}/BASE ACT 28 ENERO.xlsx', data_only=True)
    ws_emp = wb_emp.active
    emp_ids = {}          # employee_number -> uuid
    emp_name_ids = {}     # full_name_upper -> uuid

    for r in range(2, ws_emp.max_row + 1):
        clave = ws_emp.cell(r, 1).value
        if clave is None:
            continue

        emp_num = str(int(float(clave))) if isinstance(clave, (int, float)) else str(clave).strip()
        eid = gen_uuid()
        emp_ids[emp_num] = eid

        full_name = str(ws_emp.cell(r, 3).value or '').strip()
        emp_name_ids[full_name.upper().strip()] = eid

        email = ws_emp.cell(r, 4).value
        hire_date = ws_emp.cell(r, 5).value
        territory = str(ws_emp.cell(r, 6).value or '').strip()
        puesto = str(ws_emp.cell(r, 7).value or '').strip()
        sbc = ws_emp.cell(r, 8).value
        birth_date = ws_emp.cell(r, 9).value
        rfc = ws_emp.cell(r, 10).value
        curp = ws_emp.cell(r, 11).value
        address = ws_emp.cell(r, 12).value
        zip_code = ws_emp.cell(r, 13).value
        phone = ws_emp.cell(r, 14).value
        age = ws_emp.cell(r, 15).value
        orig_hire = ws_emp.cell(r, 16).value
        gender = ws_emp.cell(r, 18).value
        marital = ws_emp.cell(r, 19).value
        birth_place = ws_emp.cell(r, 20).value
        payslip = ws_emp.cell(r, 21).value

        role = map_role(puesto)

        sql_lines.append(
            f"INSERT INTO employees (id, tenant_id, employee_number, full_name, email, phone, "
            f"hire_date, original_hire_date, birth_date, territory, role, daily_salary_sbc, "
            f"rfc, curp, address, zip_code, age, gender, marital_status, birth_place, receives_payslip) "
            f"VALUES ('{eid}', '{TENANT_ID}', {sql_str(emp_num)}, {sql_str(full_name)}, {sql_str(email)}, "
            f"{sql_str(phone)}, {sql_date(hire_date)}, {sql_date(orig_hire)}, {sql_date(birth_date)}, "
            f"{sql_str(territory)}, '{role}', {sql_num(sbc)}, {sql_str(rfc)}, {sql_str(curp)}, "
            f"{sql_str(address)}, {sql_str(zip_code)}, {sql_int(age)}, {sql_str(gender)}, "
            f"{sql_str(marital)}, {sql_str(birth_place)}, {sql_bool(payslip)});"
        )
    sql_lines.append("")

    # ============================================================
    # 6. PDVs (PDV.xlsx)
    # ============================================================
    sql_lines.append("-- ============================================================")
    sql_lines.append("-- PDVs (Puntos de Venta)")
    sql_lines.append("-- ============================================================")
    pdv_ids = {}  # btl_code -> uuid
    pdv_ext_ids = {}  # external_id -> uuid

    for r in range(2, ws_pdv.max_row + 1):
        btl_code = str(ws_pdv.cell(r, 1).value or '').strip()
        if not btl_code:
            continue

        pid = gen_uuid()
        pdv_ids[btl_code] = pid
        ext_id = str(ws_pdv.cell(r, 3).value or '').strip()
        pdv_ext_ids[ext_id] = pid

        chain = str(ws_pdv.cell(r, 2).value or '').strip()
        branch = str(ws_pdv.cell(r, 4).value or '').strip()
        short = str(ws_pdv.cell(r, 5).value or '').strip()
        addr = str(ws_pdv.cell(r, 6).value or '').strip()
        terr = str(ws_pdv.cell(r, 7).value or '').strip()
        state = str(ws_pdv.cell(r, 8).value or '').strip()
        zone = str(ws_pdv.cell(r, 9).value or '').strip()
        coords = str(ws_pdv.cell(r, 10).value or '').strip()
        geocerca = ws_pdv.cell(r, 11).value
        tolerance = ws_pdv.cell(r, 12).value
        sup_name = str(ws_pdv.cell(r, 13).value or '').strip()
        sup_id_num = ws_pdv.cell(r, 14).value
        activo = ws_pdv.cell(r, 15).value
        tpdv = str(ws_pdv.cell(r, 16).value or 'FIJA').strip()
        num_dc = ws_pdv.cell(r, 17).value
        dias = str(ws_pdv.cell(r, 19).value or '').strip()
        dias_code = str(ws_pdv.cell(r, 20).value or '').strip()

        lat, lon = parse_coords(coords)
        chain_id = chain_ids.get(chain, 'NULL')
        zone_id = zone_ids.get(zone, 'NULL')

        # Lookup supervisor by employee_number
        sup_eid = 'NULL'
        if sup_id_num:
            sup_num = str(int(float(sup_id_num))) if isinstance(sup_id_num, (int, float)) else str(sup_id_num).strip()
            if sup_num in emp_ids:
                sup_eid = f"'{emp_ids[sup_num]}'"

        chain_ref = f"'{chain_id}'" if chain_id != 'NULL' else 'NULL'
        zone_ref = f"'{zone_id}'" if zone_id != 'NULL' else 'NULL'

        sql_lines.append(
            f"INSERT INTO pdvs (id, tenant_id, btl_code, chain_id, external_id, branch_name, short_name, "
            f"address, territory, state, zone_id, latitude, longitude, geofence_radius_m, tolerance_minutes, "
            f"supervisor_id, is_active, pdv_type, num_dc_assigned, working_days, working_days_code) "
            f"VALUES ('{pid}', '{TENANT_ID}', {sql_str(btl_code)}, {chain_ref}, {sql_str(ext_id)}, "
            f"{sql_str(branch)}, {sql_str(short)}, {sql_str(addr)}, {sql_str(terr)}, {sql_str(state)}, "
            f"{zone_ref}, {lat}, {lon}, {sql_int(geocerca) or 100}, {sql_int(tolerance) or 5}, "
            f"{sup_eid}, {sql_bool(activo)}, {sql_str(tpdv)}, {sql_int(num_dc) or 1}, "
            f"{sql_str(dias)}, {sql_str(dias_code)});"
        )
    sql_lines.append("")

    # ============================================================
    # 7. BONUS CONFIG (from spec)
    # ============================================================
    sql_lines.append("-- ============================================================")
    sql_lines.append("-- BONUS CONFIG")
    sql_lines.append("-- ============================================================")
    bonus_data = [
        ('CDMX_GRUPO', "ARRAY['CDMX','AGS','EDO MEX','GTO','JAL','NL','OAX','PUE','QRO','VER']", 5314.84, 6377.81),
        ('BCN', "ARRAY['BCN']", 7386.69, 8864.03),
        ('MOR_GRUPO', "ARRAY['MOR','SIN','SON','TAM','YUC','SALTILLO']", 6148.17, 7377.80),
    ]
    for group, states, base, cap in bonus_data:
        bid = gen_uuid()
        sql_lines.append(
            f"INSERT INTO bonus_config (id, tenant_id, state_group, states, base_amount, cap_amount) "
            f"VALUES ('{bid}', '{TENANT_ID}', '{group}', {states}, {base}, {cap});"
        )
    sql_lines.append("")

    # ============================================================
    # 8. LOVE BONUS TIERS (from spec)
    # ============================================================
    sql_lines.append("-- ============================================================")
    sql_lines.append("-- LOVE BONUS TIERS")
    sql_lines.append("-- ============================================================")
    love_tiers = [
        (0, 9, 0),
        (10, 20, 30),
        (21, 30, 35),
        (31, 40, 40),
        (41, 50, 45),
        (51, None, 50),
    ]
    for min_r, max_r, amount in love_tiers:
        lid = gen_uuid()
        max_val = str(max_r) if max_r else 'NULL'
        sql_lines.append(
            f"INSERT INTO love_bonus_tiers (id, tenant_id, min_registrations, max_registrations, amount_per_registration) "
            f"VALUES ('{lid}', '{TENANT_ID}', {min_r}, {max_val}, {amount});"
        )
    sql_lines.append("")

    # ============================================================
    # WRITE OUTPUT
    # ============================================================
    with open(OUTPUT_FILE, 'w', encoding='utf-8') as f:
        f.write('\n'.join(sql_lines))

    print(f"✅ Generated {OUTPUT_FILE}")
    print(f"   Tenant: {TENANT_ID}")
    print(f"   Schedule shifts: {len(shift_ids)}")
    print(f"   Product categories: {len(cat_ids)}")
    print(f"   Products: {sum(1 for l in sql_lines if 'INSERT INTO products' in l)}")
    print(f"   Missions: {sum(1 for l in sql_lines if 'INSERT INTO missions' in l)}")
    print(f"   Chains: {len(chain_ids)}")
    print(f"   Zones: {len(zone_ids)}")
    print(f"   Employees: {len(emp_ids)}")
    print(f"   PDVs: {len(pdv_ids)}")

if __name__ == '__main__':
    main()
