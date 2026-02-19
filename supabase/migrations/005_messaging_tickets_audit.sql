-- ============================================================
-- MIGRATION 005: Messaging, Tickets & Audit
-- Beteele SAAS - Supabase/PostgreSQL
-- ============================================================

-- ============================================================
-- MESSAGES (Mensajes institucionales)
-- ============================================================
CREATE TABLE messages (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  sender_id UUID NOT NULL REFERENCES employees(id),
  subject TEXT NOT NULL,
  body TEXT NOT NULL,
  target_roles TEXT[] DEFAULT '{}',    -- {'DC', 'SUP'} o vacío = todos
  target_zone_id UUID REFERENCES zones(id), -- NULL = todas las zonas
  priority TEXT NOT NULL DEFAULT 'normal' CHECK (priority IN ('normal', 'urgente')),
  status TEXT NOT NULL DEFAULT 'borrador' CHECK (status IN ('borrador', 'enviado')),
  sent_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_messages_tenant ON messages(tenant_id, sent_at DESC);

-- ============================================================
-- MESSAGE RECIPIENTS (Lectura de mensajes)
-- ============================================================
CREATE TABLE message_recipients (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  message_id UUID NOT NULL REFERENCES messages(id) ON DELETE CASCADE,
  recipient_id UUID NOT NULL REFERENCES employees(id),
  read_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (message_id, recipient_id)
);

CREATE INDEX idx_mr_recipient ON message_recipients(recipient_id, read_at);

-- ============================================================
-- TICKETS (Sistema de tickets para escalamiento)
-- ============================================================
CREATE TABLE tickets (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  ticket_number TEXT NOT NULL,
  creator_id UUID NOT NULL REFERENCES employees(id),
  assigned_to_id UUID REFERENCES employees(id),
  subject TEXT NOT NULL,
  description TEXT NOT NULL,
  category TEXT NOT NULL DEFAULT 'operativo'
    CHECK (category IN ('operativo', 'rh', 'nomina', 'logistica', 'sistema', 'otro')),
  priority TEXT NOT NULL DEFAULT 'media'
    CHECK (priority IN ('baja', 'media', 'alta', 'critica')),
  status TEXT NOT NULL DEFAULT 'abierto'
    CHECK (status IN ('abierto', 'en_progreso', 'resuelto', 'cerrado')),
  resolved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, ticket_number)
);

CREATE INDEX idx_tickets_status ON tickets(tenant_id, status);
CREATE INDEX idx_tickets_assigned ON tickets(assigned_to_id, status);
CREATE INDEX idx_tickets_creator ON tickets(creator_id);

-- Auto-generate ticket number
CREATE OR REPLACE FUNCTION generate_ticket_number()
RETURNS TRIGGER AS $$
DECLARE
  next_num INT;
BEGIN
  SELECT COALESCE(MAX(CAST(SUBSTRING(ticket_number FROM 4) AS INT)), 0) + 1
  INTO next_num
  FROM tickets
  WHERE tenant_id = NEW.tenant_id;

  NEW.ticket_number := 'TK-' || LPAD(next_num::TEXT, 5, '0');
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER auto_ticket_number
  BEFORE INSERT ON tickets
  FOR EACH ROW
  WHEN (NEW.ticket_number IS NULL OR NEW.ticket_number = '')
  EXECUTE FUNCTION generate_ticket_number();

-- ============================================================
-- TICKET COMMENTS (Respuestas en tickets)
-- ============================================================
CREATE TABLE ticket_comments (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  ticket_id UUID NOT NULL REFERENCES tickets(id) ON DELETE CASCADE,
  author_id UUID NOT NULL REFERENCES employees(id),
  body TEXT NOT NULL,
  attachment_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_tc_ticket ON ticket_comments(ticket_id, created_at);

-- ============================================================
-- AUDIT LOG (Bitácora de auditoría - INMUTABLE)
-- ============================================================
CREATE TABLE audit_log (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  timestamp TIMESTAMPTZ NOT NULL DEFAULT now(),
  user_id UUID REFERENCES employees(id),
  user_role TEXT,
  ip_address TEXT,
  user_agent TEXT,
  action TEXT NOT NULL CHECK (action IN (
    'CREAR', 'MODIFICAR', 'ELIMINAR', 'APROBAR', 'RECHAZAR', 'LOGIN', 'LOGOUT', 'LOGIN_FALLIDO'
  )),
  entity_type TEXT NOT NULL,
  entity_id UUID,
  old_values JSONB,
  new_values JSONB,
  reason TEXT,
  session_id TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
  -- No updated_at: audit log is IMMUTABLE
);

CREATE INDEX idx_audit_entity ON audit_log(entity_type, entity_id);
CREATE INDEX idx_audit_user ON audit_log(user_id, timestamp);
CREATE INDEX idx_audit_timestamp ON audit_log(tenant_id, timestamp DESC);
CREATE INDEX idx_audit_action ON audit_log(action);

-- Prevent updates and deletes on audit_log
CREATE OR REPLACE FUNCTION prevent_audit_modification()
RETURNS TRIGGER AS $$
BEGIN
  RAISE EXCEPTION 'La bitácora de auditoría es inmutable. No se permiten modificaciones ni eliminaciones.';
  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER audit_immutable_update
  BEFORE UPDATE ON audit_log
  FOR EACH ROW
  EXECUTE FUNCTION prevent_audit_modification();

CREATE TRIGGER audit_immutable_delete
  BEFORE DELETE ON audit_log
  FOR EACH ROW
  EXECUTE FUNCTION prevent_audit_modification();

-- ============================================================
-- ONBOARDING CHECKLISTS
-- ============================================================
CREATE TABLE onboarding_checklists (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  tenant_id UUID NOT NULL REFERENCES tenants(id),
  employee_id UUID NOT NULL REFERENCES employees(id),
  task_name TEXT NOT NULL,
  responsible_role TEXT NOT NULL,      -- 'RH', 'LOG', 'ADMIN', 'SUP', 'EMPLEADO'
  deadline_days INT NOT NULL DEFAULT 1, -- Días desde alta
  is_completed BOOLEAN NOT NULL DEFAULT false,
  completed_at TIMESTAMPTZ,
  completed_by UUID REFERENCES employees(id),
  evidence_url TEXT,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_onboarding_employee ON onboarding_checklists(employee_id);

-- ============================================================
-- Apply updated_at triggers
-- ============================================================
CREATE TRIGGER set_updated_at BEFORE UPDATE ON messages FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON tickets FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON onboarding_checklists FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
