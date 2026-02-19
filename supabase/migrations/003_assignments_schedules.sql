-- ============================================================
-- MIGRATION 003: Assignments & Schedules
-- Beteele SAAS - Supabase/PostgreSQL
-- ============================================================

-- ============================================================
-- ASSIGNMENTS MONTHLY (Asignaciones mensuales DC ↔ PDV)
-- ============================================================
CREATE TABLE assignments_monthly (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  dc_id UUID NOT NULL REFERENCES employees(id),
  pdv_id UUID NOT NULL REFERENCES pdvs(id),
  month TEXT NOT NULL,                -- YYYY-MM format
  type TEXT NOT NULL DEFAULT 'FIJA' CHECK (type IN ('FIJA', 'ROTATIVA', 'SEGMENTO', 'PUNTUAL')),
  supervisor_id UUID REFERENCES employees(id),
  default_entry_time TIME,
  default_exit_time TIME,
  working_days_pattern TEXT,          -- LUN-SAB, MAR-DOM, etc.
  rest_day TEXT,                      -- DOMINGO, LUNES, etc.
  start_date DATE,                    -- Para rotativas/parciales
  end_date DATE,                      -- Para rotativas/parciales
  coverage_weight DECIMAL(3,2) DEFAULT 1.00,
  previous_year_sales DECIMAL(12,2),
  growth_factor DECIMAL(5,2),
  monthly_quota DECIMAL(12,2),
  total_days INT,
  observations TEXT,
  status TEXT NOT NULL DEFAULT 'activa' CHECK (status IN ('activa', 'cancelada')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_am_dc_month ON assignments_monthly(dc_id, month);
CREATE INDEX idx_am_pdv_month ON assignments_monthly(pdv_id, month);
CREATE INDEX idx_am_tenant_month ON assignments_monthly(tenant_id, month);

-- ============================================================
-- ASSIGNMENTS DAILY (Un registro por DC × PDV × Día)
-- ============================================================
CREATE TABLE assignments_daily (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  assignment_monthly_id UUID NOT NULL REFERENCES assignments_monthly(id) ON DELETE CASCADE,
  dc_id UUID NOT NULL REFERENCES employees(id),
  pdv_id UUID NOT NULL REFERENCES pdvs(id),
  date DATE NOT NULL,
  shift_id UUID REFERENCES schedule_shifts(id),
  expected_entry TIME,
  expected_exit TIME,
  daily_quota DECIMAL(12,4),
  coverage_weight DECIMAL(3,2) DEFAULT 1.00,
  status TEXT NOT NULL DEFAULT 'activa' CHECK (status IN ('activa', 'cancelada', 'no_activo')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (dc_id, pdv_id, date)
);

CREATE INDEX idx_ad_dc_date ON assignments_daily(dc_id, date);
CREATE INDEX idx_ad_pdv_date ON assignments_daily(pdv_id, date);
CREATE INDEX idx_ad_tenant_date ON assignments_daily(tenant_id, date);
CREATE INDEX idx_ad_status ON assignments_daily(status);

-- ============================================================
-- PDV DAILY SCHEDULES (Horarios por PDV por día - San Pablo)
-- ============================================================
CREATE TABLE pdv_daily_schedules (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  pdv_id UUID NOT NULL REFERENCES pdvs(id),
  date DATE NOT NULL,
  shift_id UUID NOT NULL REFERENCES schedule_shifts(id),
  source TEXT DEFAULT 'manual',       -- 'manual', 'excel_import', 'api'
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, pdv_id, date)
);

CREATE INDEX idx_pds_pdv_date ON pdv_daily_schedules(pdv_id, date);

-- ============================================================
-- Apply updated_at triggers
-- ============================================================
CREATE TRIGGER set_updated_at BEFORE UPDATE ON assignments_monthly FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON assignments_daily FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON pdv_daily_schedules FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
