-- ============================================================
-- MIGRATION 004: Operational Tables
-- Beteele SAAS - Supabase/PostgreSQL
-- ============================================================

-- ============================================================
-- CHECK-INS (Registros de entrada/salida)
-- ============================================================
CREATE TABLE check_ins (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  dc_id UUID NOT NULL REFERENCES employees(id),
  assignment_daily_id UUID REFERENCES assignments_daily(id),
  type TEXT NOT NULL CHECK (type IN ('entry', 'exit')),
  timestamp TIMESTAMPTZ NOT NULL,
  latitude DECIMAL(10,7),
  longitude DECIMAL(10,7),
  is_within_geofence BOOLEAN DEFAULT false,
  distance_to_pdv_m INT,
  selfie_url TEXT,
  selfie_thumb_url TEXT,
  mission_id UUID REFERENCES missions(id),
  mission_completed BOOLEAN DEFAULT false,
  exception_reason TEXT,
  status TEXT NOT NULL DEFAULT 'ok' CHECK (status IN ('ok', 'excepcion', 'fuera_de_plan')),
  synced_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_checkins_dc_ts ON check_ins(dc_id, timestamp);
CREATE INDEX idx_checkins_assignment ON check_ins(assignment_daily_id);
CREATE INDEX idx_checkins_tenant_date ON check_ins(tenant_id, (timestamp::date));

-- ============================================================
-- ATTENDANCE DAY CALCULATED (Asistencia diaria calculada)
-- ============================================================
CREATE TABLE attendance_day_calculated (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  dc_id UUID NOT NULL REFERENCES employees(id),
  date DATE NOT NULL,
  final_status TEXT NOT NULL DEFAULT 'PENDIENTE'
    CHECK (final_status IN ('A', 'R', 'F', 'V', 'I', 'P', 'S', 'INCOMPLETO', 'PENDIENTE')),
  -- A=Asistencia, R=Retardo, F=Falta, V=Vacaciones, I=Incapacidad,
  -- P=Permiso, S=Suspensión, INCOMPLETO=Solo entry sin exit
  entry_check_in_id UUID REFERENCES check_ins(id),
  exit_check_in_id UUID REFERENCES check_ins(id),
  tardiness_minutes INT DEFAULT 0,
  supervisor_action TEXT DEFAULT 'pendiente'
    CHECK (supervisor_action IN ('pendiente', 'aprobada', 'rechazada', 'no_requerida')),
  supervisor_id UUID REFERENCES employees(id),
  supervisor_reason TEXT,
  validated_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (dc_id, date)
);

CREATE INDEX idx_attendance_dc_date ON attendance_day_calculated(dc_id, date);
CREATE INDEX idx_attendance_tenant_date ON attendance_day_calculated(tenant_id, date);
CREATE INDEX idx_attendance_status ON attendance_day_calculated(final_status);

-- ============================================================
-- SALES (Ventas capturadas)
-- ============================================================
CREATE TABLE sales (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  dc_id UUID NOT NULL REFERENCES employees(id),
  pdv_id UUID NOT NULL REFERENCES pdvs(id),
  assignment_daily_id UUID REFERENCES assignments_daily(id),
  date DATE NOT NULL,
  product_id UUID NOT NULL REFERENCES products(id),
  quantity INT NOT NULL DEFAULT 1 CHECK (quantity > 0),
  unit_price DECIMAL(10,2),
  total DECIMAL(12,2),
  status TEXT NOT NULL DEFAULT 'pendiente'
    CHECK (status IN ('pendiente', 'validada', 'rechazada', 'conflicto')),
  validated_by UUID REFERENCES employees(id),
  validated_at TIMESTAMPTZ,
  rejection_reason TEXT,
  synced_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_sales_dc_date ON sales(dc_id, date);
CREATE INDEX idx_sales_pdv_date ON sales(pdv_id, date);
CREATE INDEX idx_sales_status ON sales(status);
CREATE INDEX idx_sales_tenant_date ON sales(tenant_id, date);

-- ============================================================
-- LOYALTY SCANS (Registros Love ISDIN)
-- ============================================================
CREATE TABLE loyalty_scans (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  dc_id UUID NOT NULL REFERENCES employees(id),
  pdv_id UUID NOT NULL REFERENCES pdvs(id),
  date DATE NOT NULL,
  customer_email TEXT NOT NULL,
  photo_url TEXT,
  photo_thumb_url TEXT,
  status TEXT NOT NULL DEFAULT 'registrado'
    CHECK (status IN ('registrado', 'excepcion_solicitada', 'aprobada', 'rechazada')),
  exception_reason TEXT,
  synced_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_loyalty_dc_date ON loyalty_scans(dc_id, date);
CREATE INDEX idx_loyalty_email ON loyalty_scans(customer_email);
CREATE INDEX idx_loyalty_tenant_date ON loyalty_scans(tenant_id, date);

-- ============================================================
-- PAYROLL PERIODS (Periodos de nómina)
-- ============================================================
CREATE TABLE payroll_periods (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  type TEXT NOT NULL DEFAULT 'quincenal' CHECK (type IN ('quincenal', 'semanal', 'mensual')),
  period_label TEXT,                  -- "2026-02-Q1", "2026-S08"
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  cutoff_date TIMESTAMPTZ,
  payment_date DATE,
  status TEXT NOT NULL DEFAULT 'abierto' CHECK (status IN ('abierto', 'en_revision', 'cerrado')),
  total_gross DECIMAL(14,2),
  total_net DECIMAL(14,2),
  closed_by UUID REFERENCES employees(id),
  closed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================================
-- PAYROLL ADJUSTMENTS / LEDGER
-- ============================================================
CREATE TABLE payroll_adjustments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  employee_id UUID NOT NULL REFERENCES employees(id),
  original_period_id UUID NOT NULL REFERENCES payroll_periods(id),
  applied_period_id UUID REFERENCES payroll_periods(id),
  adjustment_type TEXT NOT NULL,
  amount DECIMAL(12,2) NOT NULL,      -- Positivo=percepción, Negativo=deducción
  reason TEXT NOT NULL,
  supporting_doc_url TEXT,
  status TEXT NOT NULL DEFAULT 'solicitada'
    CHECK (status IN ('solicitada', 'en_revision', 'autorizada', 'rechazada', 'procesada')),
  requested_by UUID NOT NULL REFERENCES employees(id),
  authorized_by UUID REFERENCES employees(id),
  authorized_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_pa_employee ON payroll_adjustments(employee_id);
CREATE INDEX idx_pa_period ON payroll_adjustments(original_period_id);

-- ============================================================
-- APPROVAL REQUESTS (Solicitudes de aprobación)
-- ============================================================
CREATE TABLE approval_requests (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  type TEXT NOT NULL CHECK (type IN (
    'vacaciones', 'incapacidad', 'permiso', 'cambio_tienda',
    'ajuste_nomina', 'excepcion_love', 'otro'
  )),
  requester_id UUID NOT NULL REFERENCES employees(id),
  affected_employee_id UUID NOT NULL REFERENCES employees(id),
  status TEXT NOT NULL DEFAULT 'enviada' CHECK (status IN (
    'borrador', 'enviada', 'aprobada_sup', 'rechazada_sup',
    'aprobada_coord', 'rechazada_coord', 'registrada_rh', 'cancelada'
  )),
  details JSONB NOT NULL DEFAULT '{}',
  current_approver_role TEXT,
  deadline TIMESTAMPTZ,
  resolved_at TIMESTAMPTZ,
  resolved_by UUID REFERENCES employees(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_ar_requester ON approval_requests(requester_id);
CREATE INDEX idx_ar_affected ON approval_requests(affected_employee_id);
CREATE INDEX idx_ar_status ON approval_requests(status);

-- ============================================================
-- SUMMARY TABLES (precalculadas)
-- ============================================================
CREATE TABLE dc_daily_summary (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  dc_id UUID NOT NULL REFERENCES employees(id),
  date DATE NOT NULL,
  attendance_status TEXT,
  sales_count INT DEFAULT 0,
  sales_validated INT DEFAULT 0,
  sales_total DECIMAL(12,2) DEFAULT 0,
  love_count INT DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (dc_id, date)
);

CREATE TABLE pdv_daily_summary (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  pdv_id UUID NOT NULL REFERENCES pdvs(id),
  date DATE NOT NULL,
  dc_count INT DEFAULT 0,
  sales_count INT DEFAULT 0,
  sales_total DECIMAL(12,2) DEFAULT 0,
  love_count INT DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (pdv_id, date)
);

-- ============================================================
-- Apply updated_at triggers
-- ============================================================
CREATE TRIGGER set_updated_at BEFORE UPDATE ON check_ins FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON attendance_day_calculated FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON sales FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON loyalty_scans FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON payroll_periods FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON payroll_adjustments FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON approval_requests FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON dc_daily_summary FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON pdv_daily_summary FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
