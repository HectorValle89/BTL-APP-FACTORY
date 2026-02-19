-- ============================================================
-- MIGRATION 002: Core Entity Tables
-- Beteele SAAS - Supabase/PostgreSQL
-- ============================================================

-- ============================================================
-- EMPLOYEES
-- ============================================================
CREATE TABLE employees (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  employee_number TEXT NOT NULL,
  nss TEXT,                           -- Cifrado en app layer
  full_name TEXT NOT NULL,
  first_name TEXT,
  last_name TEXT,
  email TEXT,
  phone TEXT,
  hire_date DATE,
  original_hire_date DATE,
  birth_date DATE,
  territory TEXT,
  role TEXT NOT NULL CHECK (role IN ('DC', 'SUP', 'COORD', 'ADMIN', 'RH', 'NOM', 'VENTAS', 'LOVE', 'LOG')),
  daily_salary_sbc DECIMAL(12,4),
  rfc TEXT,                           -- Cifrado en app layer
  curp TEXT,                          -- Cifrado en app layer
  address TEXT,                       -- Cifrado en app layer
  zip_code TEXT,
  age INT,
  gender TEXT CHECK (gender IN ('MUJER', 'HOMBRE', NULL)),
  marital_status TEXT,
  birth_place TEXT,
  receives_payslip BOOLEAN DEFAULT true,
  status TEXT NOT NULL DEFAULT 'activo' CHECK (status IN ('pre_alta', 'activo', 'vacaciones', 'incapacidad', 'suspendido', 'baja')),
  supervisor_id UUID REFERENCES employees(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, employee_number)
);

CREATE INDEX idx_employees_tenant_role ON employees(tenant_id, role);
CREATE INDEX idx_employees_supervisor ON employees(supervisor_id);
CREATE INDEX idx_employees_status ON employees(tenant_id, status);

-- ============================================================
-- PDVs (Puntos de Venta)
-- ============================================================
CREATE TABLE pdvs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  btl_code TEXT NOT NULL,
  chain_id UUID NOT NULL REFERENCES chains(id),
  external_id TEXT,                   -- ID PDV original (N266, M821, 20...)
  branch_name TEXT NOT NULL,
  short_name TEXT,
  address TEXT,
  territory TEXT,
  state TEXT,                         -- Entidad federativa
  zone_id UUID REFERENCES zones(id),
  latitude DECIMAL(10,7),
  longitude DECIMAL(10,7),
  geofence_radius_m INT NOT NULL DEFAULT 100,
  tolerance_minutes INT NOT NULL DEFAULT 5,
  supervisor_id UUID REFERENCES employees(id),
  is_active BOOLEAN NOT NULL DEFAULT true,
  pdv_type TEXT DEFAULT 'FIJA' CHECK (pdv_type IN ('FIJA', 'ROTATIVA', 'SEGMENTO', 'PUNTUAL')),
  num_dc_assigned INT DEFAULT 1,
  working_days TEXT,                  -- LUN-SAB, MAR-DOM, etc.
  working_days_code TEXT,             -- L-M-X-J-V-S
  rest_day TEXT,                      -- DOMINGO, LUNES, etc.
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, btl_code)
);

CREATE INDEX idx_pdvs_chain ON pdvs(chain_id);
CREATE INDEX idx_pdvs_zone ON pdvs(zone_id);
CREATE INDEX idx_pdvs_supervisor ON pdvs(supervisor_id);
CREATE INDEX idx_pdvs_tenant_active ON pdvs(tenant_id, is_active);

-- ============================================================
-- PRODUCTS (Catálogo de productos)
-- ============================================================
CREATE TABLE products (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  category_id UUID NOT NULL REFERENCES product_categories(id),
  sku TEXT NOT NULL,                  -- EAN-13
  name TEXT NOT NULL,
  short_name TEXT,
  is_top30 BOOLEAN NOT NULL DEFAULT false,
  is_active BOOLEAN NOT NULL DEFAULT true,
  unit_price DECIMAL(10,2),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, sku)
);

CREATE INDEX idx_products_category ON products(category_id);

-- ============================================================
-- MISSIONS (Misiones antifraude para check-in)
-- ============================================================
CREATE TABLE missions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  code TEXT NOT NULL,
  weight INT NOT NULL DEFAULT 1 CHECK (weight BETWEEN 1 AND 3),
  instruction TEXT NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, code)
);

-- ============================================================
-- Apply updated_at triggers
-- ============================================================
CREATE TRIGGER set_updated_at BEFORE UPDATE ON employees FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON pdvs FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON products FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON missions FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
