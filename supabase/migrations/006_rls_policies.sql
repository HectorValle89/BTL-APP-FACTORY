-- ============================================================
-- MIGRATION 006: Row Level Security (RLS) Policies
-- Beteele SAAS - Supabase/PostgreSQL
-- ============================================================

-- Enable RLS on all tables
ALTER TABLE tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE chains ENABLE ROW LEVEL SECURITY;
ALTER TABLE zones ENABLE ROW LEVEL SECURITY;
ALTER TABLE product_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE schedule_shifts ENABLE ROW LEVEL SECURITY;
ALTER TABLE bonus_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE love_bonus_tiers ENABLE ROW LEVEL SECURITY;
ALTER TABLE employees ENABLE ROW LEVEL SECURITY;
ALTER TABLE pdvs ENABLE ROW LEVEL SECURITY;
ALTER TABLE products ENABLE ROW LEVEL SECURITY;
ALTER TABLE missions ENABLE ROW LEVEL SECURITY;
ALTER TABLE assignments_monthly ENABLE ROW LEVEL SECURITY;
ALTER TABLE assignments_daily ENABLE ROW LEVEL SECURITY;
ALTER TABLE pdv_daily_schedules ENABLE ROW LEVEL SECURITY;
ALTER TABLE check_ins ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance_day_calculated ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales ENABLE ROW LEVEL SECURITY;
ALTER TABLE loyalty_scans ENABLE ROW LEVEL SECURITY;
ALTER TABLE payroll_periods ENABLE ROW LEVEL SECURITY;
ALTER TABLE payroll_adjustments ENABLE ROW LEVEL SECURITY;
ALTER TABLE approval_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE dc_daily_summary ENABLE ROW LEVEL SECURITY;
ALTER TABLE pdv_daily_summary ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE message_recipients ENABLE ROW LEVEL SECURITY;
ALTER TABLE tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE ticket_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE onboarding_checklists ENABLE ROW LEVEL SECURITY;

-- ============================================================
-- Helper function: get current user's employee record
-- ============================================================
CREATE OR REPLACE FUNCTION get_my_employee()
RETURNS employees AS $$
  SELECT * FROM employees WHERE id = auth.uid() LIMIT 1;
$$ LANGUAGE sql SECURITY DEFINER STABLE;

CREATE OR REPLACE FUNCTION get_my_tenant_id()
RETURNS UUID AS $$
  SELECT tenant_id FROM employees WHERE id = auth.uid() LIMIT 1;
$$ LANGUAGE sql SECURITY DEFINER STABLE;

CREATE OR REPLACE FUNCTION get_my_role()
RETURNS TEXT AS $$
  SELECT role FROM employees WHERE id = auth.uid() LIMIT 1;
$$ LANGUAGE sql SECURITY DEFINER STABLE;

-- ============================================================
-- TENANT ISOLATION (applies to ALL tables)
-- Every table with tenant_id gets this base policy
-- ============================================================

-- Catalog tables: readable by all authenticated users of same tenant
CREATE POLICY tenant_read ON chains FOR SELECT USING (tenant_id = get_my_tenant_id());
CREATE POLICY tenant_read ON zones FOR SELECT USING (tenant_id = get_my_tenant_id());
CREATE POLICY tenant_read ON product_categories FOR SELECT USING (tenant_id = get_my_tenant_id());
CREATE POLICY tenant_read ON schedule_shifts FOR SELECT USING (tenant_id = get_my_tenant_id());
CREATE POLICY tenant_read ON products FOR SELECT USING (tenant_id = get_my_tenant_id());
CREATE POLICY tenant_read ON missions FOR SELECT USING (tenant_id = get_my_tenant_id());
CREATE POLICY tenant_read ON bonus_config FOR SELECT USING (tenant_id = get_my_tenant_id());
CREATE POLICY tenant_read ON love_bonus_tiers FOR SELECT USING (tenant_id = get_my_tenant_id());

-- Catalog tables: writable only by ADMIN
CREATE POLICY admin_write ON chains FOR ALL USING (tenant_id = get_my_tenant_id() AND get_my_role() = 'ADMIN');
CREATE POLICY admin_write ON zones FOR ALL USING (tenant_id = get_my_tenant_id() AND get_my_role() = 'ADMIN');
CREATE POLICY admin_write ON product_categories FOR ALL USING (tenant_id = get_my_tenant_id() AND get_my_role() = 'ADMIN');
CREATE POLICY admin_write ON schedule_shifts FOR ALL USING (tenant_id = get_my_tenant_id() AND get_my_role() = 'ADMIN');
CREATE POLICY admin_write ON products FOR ALL USING (tenant_id = get_my_tenant_id() AND get_my_role() IN ('ADMIN', 'VENTAS'));
CREATE POLICY admin_write ON missions FOR ALL USING (tenant_id = get_my_tenant_id() AND get_my_role() = 'ADMIN');
CREATE POLICY admin_write ON bonus_config FOR ALL USING (tenant_id = get_my_tenant_id() AND get_my_role() = 'ADMIN');
CREATE POLICY admin_write ON love_bonus_tiers FOR ALL USING (tenant_id = get_my_tenant_id() AND get_my_role() = 'ADMIN');

-- ============================================================
-- EMPLOYEES
-- ============================================================
-- DC: only own record
CREATE POLICY dc_own ON employees FOR SELECT USING (
  tenant_id = get_my_tenant_id() AND (
    get_my_role() IN ('ADMIN', 'RH', 'COORD', 'NOM') OR
    (get_my_role() = 'SUP' AND (supervisor_id = auth.uid() OR id = auth.uid())) OR
    (get_my_role() = 'DC' AND id = auth.uid())
  )
);
-- Write: only ADMIN and RH
CREATE POLICY employee_write ON employees FOR INSERT WITH CHECK (
  tenant_id = get_my_tenant_id() AND get_my_role() IN ('ADMIN', 'RH')
);
CREATE POLICY employee_update ON employees FOR UPDATE USING (
  tenant_id = get_my_tenant_id() AND get_my_role() IN ('ADMIN', 'RH')
);

-- ============================================================
-- PDVs
-- ============================================================
CREATE POLICY pdv_read ON pdvs FOR SELECT USING (tenant_id = get_my_tenant_id());
CREATE POLICY pdv_write ON pdvs FOR ALL USING (
  tenant_id = get_my_tenant_id() AND get_my_role() = 'ADMIN'
);

-- ============================================================
-- ASSIGNMENTS
-- ============================================================
CREATE POLICY am_read ON assignments_monthly FOR SELECT USING (
  tenant_id = get_my_tenant_id() AND (
    get_my_role() IN ('ADMIN', 'COORD', 'VENTAS') OR
    (get_my_role() = 'SUP' AND supervisor_id = auth.uid()) OR
    (get_my_role() = 'DC' AND dc_id = auth.uid())
  )
);
CREATE POLICY am_write ON assignments_monthly FOR ALL USING (
  tenant_id = get_my_tenant_id() AND get_my_role() = 'ADMIN'
);

CREATE POLICY ad_read ON assignments_daily FOR SELECT USING (
  tenant_id = get_my_tenant_id() AND (
    get_my_role() IN ('ADMIN', 'COORD', 'VENTAS') OR
    (get_my_role() = 'DC' AND dc_id = auth.uid()) OR
    (get_my_role() = 'SUP')
  )
);

-- ============================================================
-- CHECK-INS: DC creates own, SUP reads team
-- ============================================================
CREATE POLICY checkin_dc_insert ON check_ins FOR INSERT WITH CHECK (
  tenant_id = get_my_tenant_id() AND dc_id = auth.uid()
);
CREATE POLICY checkin_read ON check_ins FOR SELECT USING (
  tenant_id = get_my_tenant_id() AND (
    get_my_role() IN ('ADMIN', 'COORD') OR
    (get_my_role() = 'DC' AND dc_id = auth.uid()) OR
    (get_my_role() = 'SUP')
  )
);

-- ============================================================
-- SALES: DC creates own, SUP validates
-- ============================================================
CREATE POLICY sales_dc_insert ON sales FOR INSERT WITH CHECK (
  tenant_id = get_my_tenant_id() AND dc_id = auth.uid()
);
CREATE POLICY sales_read ON sales FOR SELECT USING (
  tenant_id = get_my_tenant_id() AND (
    get_my_role() IN ('ADMIN', 'COORD', 'VENTAS') OR
    (get_my_role() = 'DC' AND dc_id = auth.uid()) OR
    (get_my_role() = 'SUP')
  )
);
CREATE POLICY sales_sup_validate ON sales FOR UPDATE USING (
  tenant_id = get_my_tenant_id() AND get_my_role() IN ('SUP', 'ADMIN', 'COORD')
);

-- ============================================================
-- LOYALTY SCANS: DC creates own
-- ============================================================
CREATE POLICY love_dc_insert ON loyalty_scans FOR INSERT WITH CHECK (
  tenant_id = get_my_tenant_id() AND dc_id = auth.uid()
);
CREATE POLICY love_read ON loyalty_scans FOR SELECT USING (
  tenant_id = get_my_tenant_id() AND (
    get_my_role() IN ('ADMIN', 'LOVE', 'COORD') OR
    (get_my_role() = 'DC' AND dc_id = auth.uid()) OR
    (get_my_role() = 'SUP')
  )
);

-- ============================================================
-- PAYROLL: only NOM and ADMIN
-- ============================================================
CREATE POLICY payroll_read ON payroll_periods FOR SELECT USING (
  tenant_id = get_my_tenant_id() AND get_my_role() IN ('NOM', 'ADMIN')
);
CREATE POLICY payroll_write ON payroll_periods FOR ALL USING (
  tenant_id = get_my_tenant_id() AND get_my_role() IN ('NOM', 'ADMIN')
);
CREATE POLICY pa_read ON payroll_adjustments FOR SELECT USING (
  tenant_id = get_my_tenant_id() AND get_my_role() IN ('NOM', 'ADMIN')
);
CREATE POLICY pa_write ON payroll_adjustments FOR ALL USING (
  tenant_id = get_my_tenant_id() AND get_my_role() IN ('NOM', 'ADMIN')
);

-- ============================================================
-- AUDIT LOG: only ADMIN can read, nobody can write via API
-- (inserts happen via server-side triggers/functions)
-- ============================================================
CREATE POLICY audit_read ON audit_log FOR SELECT USING (
  tenant_id = get_my_tenant_id() AND get_my_role() = 'ADMIN'
);

-- ============================================================
-- MESSAGES & TICKETS: tenant-scoped
-- ============================================================
CREATE POLICY msg_read ON messages FOR SELECT USING (tenant_id = get_my_tenant_id());
CREATE POLICY msg_write ON messages FOR INSERT WITH CHECK (
  tenant_id = get_my_tenant_id() AND get_my_role() IN ('ADMIN', 'COORD', 'SUP', 'RH', 'NOM', 'VENTAS', 'LOVE')
);
CREATE POLICY mr_read ON message_recipients FOR SELECT USING (recipient_id = auth.uid());
CREATE POLICY mr_update ON message_recipients FOR UPDATE USING (recipient_id = auth.uid());

CREATE POLICY ticket_read ON tickets FOR SELECT USING (
  tenant_id = get_my_tenant_id() AND (
    creator_id = auth.uid() OR assigned_to_id = auth.uid() OR get_my_role() = 'ADMIN'
  )
);
CREATE POLICY ticket_create ON tickets FOR INSERT WITH CHECK (tenant_id = get_my_tenant_id());
CREATE POLICY tc_read ON ticket_comments FOR SELECT USING (
  ticket_id IN (SELECT id FROM tickets WHERE tenant_id = get_my_tenant_id())
);
CREATE POLICY tc_create ON ticket_comments FOR INSERT WITH CHECK (
  ticket_id IN (SELECT id FROM tickets WHERE tenant_id = get_my_tenant_id())
);

-- ============================================================
-- SUMMARIES & SCHEDULES: tenant-scoped read
-- ============================================================
CREATE POLICY summary_read ON dc_daily_summary FOR SELECT USING (tenant_id = get_my_tenant_id());
CREATE POLICY summary_read ON pdv_daily_summary FOR SELECT USING (tenant_id = get_my_tenant_id());
CREATE POLICY schedule_read ON pdv_daily_schedules FOR SELECT USING (tenant_id = get_my_tenant_id());
CREATE POLICY schedule_write ON pdv_daily_schedules FOR ALL USING (
  tenant_id = get_my_tenant_id() AND get_my_role() = 'ADMIN'
);

-- Approval requests
CREATE POLICY ar_read ON approval_requests FOR SELECT USING (
  tenant_id = get_my_tenant_id() AND (
    requester_id = auth.uid() OR
    affected_employee_id = auth.uid() OR
    get_my_role() IN ('ADMIN', 'SUP', 'COORD', 'RH')
  )
);
CREATE POLICY ar_create ON approval_requests FOR INSERT WITH CHECK (tenant_id = get_my_tenant_id());
CREATE POLICY ar_update ON approval_requests FOR UPDATE USING (
  tenant_id = get_my_tenant_id() AND get_my_role() IN ('SUP', 'COORD', 'RH', 'ADMIN')
);

-- Onboarding
CREATE POLICY onboard_read ON onboarding_checklists FOR SELECT USING (
  tenant_id = get_my_tenant_id() AND get_my_role() IN ('ADMIN', 'RH', 'LOG', 'SUP')
);
CREATE POLICY onboard_write ON onboarding_checklists FOR ALL USING (
  tenant_id = get_my_tenant_id() AND get_my_role() IN ('ADMIN', 'RH', 'LOG', 'SUP')
);

-- Attendance
CREATE POLICY att_read ON attendance_day_calculated FOR SELECT USING (
  tenant_id = get_my_tenant_id() AND (
    get_my_role() IN ('ADMIN', 'COORD', 'NOM', 'RH') OR
    (get_my_role() = 'DC' AND dc_id = auth.uid()) OR
    (get_my_role() = 'SUP')
  )
);
CREATE POLICY att_write ON attendance_day_calculated FOR ALL USING (
  tenant_id = get_my_tenant_id() AND get_my_role() IN ('SUP', 'ADMIN')
);
