# ESPECIFICACIÓN TÉCNICA — BETEELE APP v1.0
## Por ARTOLA GROUP

> **Documento:** Especificación Técnica Integral  
> **Versión:** 1.0  
> **Fecha:** 2026-02-19  
> **Autor:** Arquitecto de Software Senior (IA)  
> **Estado:** Borrador para revisión  

---

## ÍNDICE

1. [Visión General](#1-visión-general)
2. [Stack Tecnológico](#2-stack-tecnológico)
3. [Arquitectura del Sistema](#3-arquitectura-del-sistema)
4. [Modelo de Datos](#4-modelo-de-datos)
5. [Roles y Permisos (RBAC)](#5-roles-y-permisos-rbac)
6. [Módulos Funcionales](#6-módulos-funcionales)
7. [Flujos de Aprobación](#7-flujos-de-aprobación)
8. [Reglas de Negocio Críticas](#8-reglas-de-negocio-críticas)
9. [Fórmulas de Bonos y Comisiones](#9-fórmulas-de-bonos-y-comisiones)
10. [Optimización y Rendimiento](#10-optimización-y-rendimiento)
11. [Seguridad y Privacidad](#11-seguridad-y-privacidad)
12. [Auditoría Global](#12-auditoría-global)
13. [Contingencia y Backups](#13-contingencia-y-backups)
14. [Onboarding de Empleados](#14-onboarding-de-empleados)
15. [Dashboards por Rol](#15-dashboards-por-rol)
16. [Multitenant](#16-multitenant)
17. [Pendientes de Definición](#17-pendientes-de-definición)

---

## 1. VISIÓN GENERAL

### 1.1 Propósito

BETEELE APP es una plataforma SaaS B2B de gestión integral de promotoría de campo. Administra el ciclo de vida completo de operaciones BTL: desde la asignación de promotores a puntos de venta, control de asistencia con geolocalización y selfie antifraude, captura de ventas con validación multinivel, gestión de nómina con cálculo automatizado de bonos, hasta programas de lealtad (Love ISDIN) y logística de materiales.

### 1.2 Usuarios objetivo

| Rol | Cantidad estimada | Dispositivo principal |
|-----|-------------------|----------------------|
| Promotor (DC) | 200-500 | Móvil (PWA) |
| Supervisor | 30-60 | Móvil + Web |
| Coordinador | 5-10 | Web |
| Admin/GOD | 2-5 | Web |
| RH | 3-5 | Web |
| Nómina | 2-3 | Web |
| Ventas | 3-5 | Web |
| Love ISDIN Admin | 1-3 | Web |
| Logística | 1-3 | Web |

### 1.3 Principios rectores

- **Offline-First**: Cola de sincronización con IndexedDB (Dexie.js).
- **Atomicidad Diaria**: La unidad mínima de verdad es el DÍA (`assignments_daily`).
- **Inmutabilidad histórica**: Nunca se reescribe el pasado; ajustes vía Ledger.
- **Evidencia fotográfica**: Selfies comprimidas < 200KB, con sello de fecha/hora.
- **Trazabilidad total**: Toda acción sensible queda en bitácora de auditoría.

---

## 2. STACK TECNOLÓGICO

| Capa | Tecnología | Justificación |
|------|------------|---------------|
| **Frontend** | Next.js 16 (App Router) + React 19 + TypeScript | Full-stack, Turbopack, SSR/SSG |
| **Estilos** | Tailwind CSS 3.4 | Mobile-First, utility-first |
| **Estado cliente** | Zustand + Dexie.js (IndexedDB) | Estado global + offline cache |
| **Animaciones** | Framer Motion | Micro-animaciones premium |
| **3D** | React Three Fiber + Drei | Elementos visuales landing |
| **Backend** | Supabase (Auth + PostgreSQL + Storage + Realtime) | Auth, RLS, WebSockets nativos |
| **Validación** | Zod | Type-safe runtime + compile-time |
| **Deploy Frontend** | Cloudflare Pages | Edge, bajo costo |
| **Deploy Backend** | Supabase Cloud (o VPS Hetzner con self-hosted) | *Pendiente de definición* |
| **OCR/IA** | Tesseract.js (client-side, gratuito) | Lectura de documentos de identidad |
| **Notificaciones** | Web Push API + Service Worker | Push notifications PWA |

> [!NOTE]
> **Decisión confirmada (2026-02-19)**: Backend = **Supabase**. Se seleccionó por RLS nativo, Auth integrada, y Realtime con WebSockets.

---

## 3. ARQUITECTURA DEL SISTEMA

### 3.1 Diagrama de alto nivel

```mermaid
graph TB
    subgraph "Cliente (PWA)"
        A["App Next.js (PWA)"]
        B["IndexedDB / Dexie.js"]
        C["Service Worker"]
    end

    subgraph "CDN / Edge"
        D["Cloudflare Pages"]
        E["Cloudflare WAF"]
    end

    subgraph "Backend"
        F["Supabase Auth"]
        G["Supabase PostgreSQL"]
        H["Supabase Storage"]
        I["Supabase Realtime"]
        J["Edge Functions"]
    end

    subgraph "Servicios Externos"
        K["OCR/IA API"]
        L["Servicio de Email"]
    end

    A --> B
    A --> C
    A --> D
    D --> E
    E --> F
    E --> G
    E --> H
    A -.->|WebSocket| I
    J --> K
    J --> L
    G --> J
```

### 3.2 Arquitectura Feature-First

```
src/
├── app/                          # Next.js App Router
│   ├── (auth)/                   # Rutas protegidas por Auth
│   │   ├── login/
│   │   └── reset-password/
│   ├── (dashboard)/              # Rutas por rol
│   │   ├── dc/                   # Promotor
│   │   ├── supervisor/
│   │   ├── coordinador/
│   │   ├── admin/
│   │   ├── rh/
│   │   ├── nomina/
│   │   ├── ventas/
│   │   ├── love-isdin/
│   │   └── logistica/
│   ├── layout.tsx
│   └── page.tsx                  # Landing pública
│
├── features/                     # Organizadas por funcionalidad
│   ├── auth/
│   ├── attendance/               # Check-in/out, geocerca
│   ├── assignments/              # Asignaciones mensuales/diarias
│   ├── sales/                    # Captura y validación de ventas
│   ├── love-isdin/               # Registros del programa
│   ├── payroll/                  # Nómina, periodos, ledger
│   ├── hr/                       # Altas, bajas, expediente
│   ├── logistics/                # Envíos, activos
│   ├── approvals/                # Flujos de aprobación
│   ├── incidents/                # Catálogo de incidencias
│   ├── reports/                  # Reportes y dashboards
│   ├── notifications/            # Push, bandeja
│   ├── audit/                    # Bitácora
│   └── sync/                     # Cola offline, deltas
│
└── shared/
    ├── components/               # Button, Card, Modal...
    ├── hooks/                    # useAuth, useGeo, useSync
    ├── lib/                      # supabase.ts, dexie.ts
    ├── types/                    # Interfaces globales
    └── utils/                    # Helpers
```

### 3.3 Patrón Offline-First

```mermaid
sequenceDiagram
    participant U as Usuario
    participant App as App (PWA)
    participant IDB as IndexedDB
    participant SW as Service Worker
    participant API as Supabase API

    U->>App: Acción (check-in, venta)
    App->>IDB: Guardar localmente (estado: pendiente)
    App->>U: Confirmación inmediata

    alt Hay conexión
        SW->>IDB: Leer cola pendiente
        SW->>API: Enviar registros (texto primero)
        API-->>SW: OK
        SW->>IDB: Marcar como sincronizado
        SW->>API: Enviar fotos comprimidas
        API-->>SW: OK
    else Sin conexión
        SW->>SW: Reintentar con backoff exponencial
        Note over SW: 1min → 5min → 15min → 1h
    end
```

---

## 4. MODELO DE DATOS

### 4.1 Entidades principales

> [!NOTE]
> Todas las tablas incluyen `tenant_id` para soporte multitenant futuro, además de `created_at` y `updated_at`.

#### Tabla: `tenants`
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador único |
| name | TEXT | Nombre de la agencia/cliente |
| config | JSONB | Reglas de negocio específicas |
| status | ENUM | activo, inactivo |

#### Tabla: `employees`
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador único |
| tenant_id | UUID FK | Referencia a tenant |
| employee_number | TEXT UNIQUE | Número asignado por RH |
| first_name | TEXT | Nombre(s) |
| last_name | TEXT | Apellidos |
| curp | TEXT (cifrado) | CURP |
| rfc | TEXT (cifrado) | RFC |
| email | TEXT | Correo electrónico |
| phone | TEXT | Teléfono |
| address | TEXT (cifrado) | Domicilio completo |
| state | TEXT | Estado de la república (para bonos) |
| role | ENUM | DC, SUP, COORD, ADMIN, RH, NOM, VENTAS, LOVE, LOG |
| status | ENUM | pre_alta, activo, vacaciones, incapacidad, suspendido, baja |
| hire_date | DATE | Fecha de ingreso |
| termination_date | DATE | Fecha de baja (nullable) |
| is_rehirable | BOOLEAN | ¿Recontratable? |
| daily_salary | DECIMAL | Salario diario |

#### Tabla: `users`
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Auth ID (Supabase Auth) |
| tenant_id | UUID FK | Referencia a tenant |
| employee_id | UUID FK | Referencia a employee |
| username | TEXT UNIQUE | Formato: PREFIJO-NUM (ej. DC-12345) |
| role | ENUM | Mismo que employee.role |
| status | ENUM | activo, bloqueado |
| must_change_password | BOOLEAN | Forzar cambio al primer login |

#### Tabla: `pdvs` (Puntos de Venta)
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador único |
| tenant_id | UUID FK | Referencia a tenant |
| name | TEXT | Nombre de la tienda |
| chain_id | UUID FK | Cadena (San Pablo, etc.) |
| address | TEXT | Dirección |
| latitude | DECIMAL | Latitud |
| longitude | DECIMAL | Longitud |
| geofence_radius_m | INT | Radio de geocerca en metros (default: 100) |
| zone_id | UUID FK | Zona geográfica |
| status | ENUM | activo, inactivo |

#### Tabla: `chains` (Cadenas)
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador |
| tenant_id | UUID FK | Referencia a tenant |
| name | TEXT | Nombre (San Pablo, Liverpool, etc.) |
| default_schedule | JSONB | Horario estándar {entry, exit} |
| weekly_schedule | JSONB | Horario por día de semana |
| tolerance_minutes | INT | Tolerancia para retardos (default: 5 min) |

#### Tabla: `assignments_monthly`
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador |
| tenant_id | UUID FK | Referencia a tenant |
| dc_id | UUID FK | Promotor |
| pdv_id | UUID FK | Tienda |
| month | TEXT | Formato YYYY-MM |
| type | ENUM | base, puntual, segmento |
| coverage_weight | DECIMAL | Peso 0.0-1.0 |
| start_date | DATE | Inicio de vigencia |
| end_date | DATE | Fin de vigencia |
| status | ENUM | activa, cancelada |

#### Tabla: `assignments_daily`
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador |
| tenant_id | UUID FK | Referencia a tenant |
| dc_id | UUID FK | Promotor |
| pdv_id | UUID FK | Tienda |
| date | DATE | Fecha del día |
| expected_entry | TIME | Hora de entrada esperada (snapshot) |
| expected_exit | TIME | Hora de salida esperada (snapshot) |
| coverage_weight | DECIMAL | Peso de cobertura |
| quota_assigned | DECIMAL | Cuota diaria asignada (unidades) |
| source_assignment_id | UUID FK | Asignación mensual origen |
| status | ENUM | activa, cancelada, no_activo |

#### Tabla: `check_ins`
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador |
| tenant_id | UUID FK | Referencia a tenant |
| dc_id | UUID FK | Promotor |
| assignment_daily_id | UUID FK | Asignación diaria |
| type | ENUM | entry, exit |
| timestamp | TIMESTAMPTZ | Hora real del registro |
| latitude | DECIMAL | Ubicación GPS |
| longitude | DECIMAL | Ubicación GPS |
| is_within_geofence | BOOLEAN | ¿Dentro de geocerca? |
| distance_to_pdv_m | INT | Distancia al PDV en metros |
| selfie_url | TEXT | URL de la foto |
| selfie_thumb_url | TEXT | URL del thumbnail |
| mission_id | UUID FK | Misión antifraude asignada |
| mission_completed | BOOLEAN | ¿Cumplió la misión? |
| exception_reason | TEXT | Motivo si hay excepción |
| status | ENUM | ok, excepcion, fuera_de_plan |
| synced_at | TIMESTAMPTZ | Fecha de sincronización |

#### Tabla: `attendance_day_calculated`
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador |
| tenant_id | UUID FK | Referencia a tenant |
| dc_id | UUID FK | Promotor |
| date | DATE | Fecha |
| final_status | ENUM | A, R, F, V, I, P, S, INCOMPLETO |
| entry_check_in_id | UUID FK | Check-in de entrada |
| exit_check_in_id | UUID FK | Check-in de salida |
| tardiness_minutes | INT | Minutos de retardo |
| supervisor_action | ENUM | pendiente, aprobada, rechazada |
| supervisor_id | UUID FK | Quién validó |
| supervisor_reason | TEXT | Motivo de aprobación/rechazo |
| validated_at | TIMESTAMPTZ | Cuándo se validó |

#### Tabla: `sales`
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador |
| tenant_id | UUID FK | Referencia a tenant |
| dc_id | UUID FK | Promotor |
| pdv_id | UUID FK | Tienda |
| assignment_daily_id | UUID FK | Asignación del día |
| date | DATE | Fecha de la venta |
| product_id | UUID FK | Producto vendido |
| quantity | INT | Cantidad |
| unit_price | DECIMAL | Precio unitario |
| total | DECIMAL | Total |
| status | ENUM | pendiente, validada, rechazada, conflicto |
| validated_by | UUID FK | Supervisor que validó |
| validated_at | TIMESTAMPTZ | Cuándo se validó |
| rejection_reason | TEXT | Motivo si rechazada |

#### Tabla: `loyalty_scans` (Love ISDIN)
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador |
| tenant_id | UUID FK | Referencia a tenant |
| dc_id | UUID FK | Promotor |
| pdv_id | UUID FK | Tienda |
| date | DATE | Fecha |
| customer_email | TEXT | Correo del cliente |
| photo_url | TEXT | Foto (nullable) |
| photo_thumb_url | TEXT | Thumbnail |
| qr_code_id | UUID FK | QR del promotor |
| status | ENUM | registrado, excepcion_solicitada, aprobada, rechazada |
| exception_reason | TEXT | Motivo de excepción |

#### Tabla: `payroll_periods`
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador |
| tenant_id | UUID FK | Referencia a tenant |
| type | ENUM | quincenal, semanal, mensual |
| start_date | DATE | Inicio del periodo |
| end_date | DATE | Fin del periodo |
| cutoff_date | TIMESTAMPTZ | Fecha de corte |
| payment_date | DATE | Fecha de pago estimada |
| status | ENUM | abierto, en_revision, cerrado |
| total_gross | DECIMAL | Total bruto calculado |
| total_net | DECIMAL | Total neto calculado |
| closed_by | UUID FK | Quién cerró |
| closed_at | TIMESTAMPTZ | Cuándo se cerró |

#### Tabla: `payroll_adjustments` (Ledger)
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador |
| tenant_id | UUID FK | Referencia a tenant |
| employee_id | UUID FK | Empleado afectado |
| original_period_id | UUID FK | Periodo al que corresponde |
| adjustment_type | TEXT | Concepto del ajuste |
| amount | DECIMAL | Monto (+/-) |
| reason | TEXT | Motivo obligatorio |
| supporting_doc_url | TEXT | Documento soporte |
| status | ENUM | solicitada, en_revision, autorizada, rechazada, procesada |
| requested_by | UUID FK | Quién solicitó |
| authorized_by | UUID FK | Quién autorizó |

#### Tabla: `approval_requests`
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador |
| tenant_id | UUID FK | Referencia a tenant |
| type | ENUM | vacaciones, incapacidad, permiso, cambio_tienda, ajuste_nomina, excepcion_love |
| requester_id | UUID FK | Quién solicita |
| affected_employee_id | UUID FK | Empleado afectado |
| status | ENUM | borrador, enviada, aprobada_sup, rechazada_sup, aprobada_coord, rechazada_coord, registrada_rh, cancelada |
| details | JSONB | Datos específicos (fechas, motivo, etc.) |
| current_approver_role | ENUM | supervisor, coordinador, rh |
| deadline | TIMESTAMPTZ | Fecha límite de respuesta |

#### Tabla: `audit_log`
| Campo | Tipo | Descripción |
|-------|------|-------------|
| id | UUID PK | Identificador |
| tenant_id | UUID FK | Referencia a tenant |
| timestamp | TIMESTAMPTZ | Fecha y hora |
| user_id | UUID FK | Quién realizó la acción |
| user_role | TEXT | Rol en ese momento |
| ip_address | TEXT | IP |
| user_agent | TEXT | Navegador/app |
| action | ENUM | CREAR, MODIFICAR, ELIMINAR, APROBAR, RECHAZAR |
| entity_type | TEXT | Tipo de entidad afectada |
| entity_id | UUID | ID de la entidad |
| old_values | JSONB | Valores anteriores |
| new_values | JSONB | Valores nuevos |
| reason | TEXT | Motivo (si aplica) |
| session_id | TEXT | ID de sesión |

### 4.2 Tablas de resumen precalculadas

| Tabla | Propósito | Actualización |
|-------|-----------|---------------|
| `dc_daily_summary` | Ventas, Love, asistencia por DC/día | Trigger en cada evento |
| `pdv_daily_summary` | Totales por tienda/día | Trigger en cada evento |
| `supervisor_weekly_summary` | Visitas y cumplimiento por supervisor/semana | Batch nocturno |
| `pdv_monthly_quota` | Cuota mensual y diaria por tienda | Al asignar cuotas |
| `dc_monthly_bonus` | Bono calculado por DC/mes | Al cierre del mes |
| `dc_monthly_love` | Registros Love válidos por DC/mes | Al cierre del mes |

### 4.3 Índices recomendados

```sql
-- Asignaciones diarias
CREATE INDEX idx_assignments_daily_dc_date ON assignments_daily(dc_id, date);
CREATE INDEX idx_assignments_daily_pdv_date ON assignments_daily(pdv_id, date);

-- Check-ins
CREATE INDEX idx_check_ins_dc_date ON check_ins(dc_id, date(timestamp));
CREATE INDEX idx_check_ins_pdv_date ON check_ins(assignment_daily_id);

-- Ventas
CREATE INDEX idx_sales_dc_date ON sales(dc_id, date);
CREATE INDEX idx_sales_pdv_date ON sales(pdv_id, date);
CREATE INDEX idx_sales_status ON sales(status);

-- Usuarios
CREATE INDEX idx_users_username ON users(username);
CREATE INDEX idx_users_tenant_role ON users(tenant_id, role);

-- Auditoría
CREATE INDEX idx_audit_entity ON audit_log(entity_type, entity_id);
CREATE INDEX idx_audit_user ON audit_log(user_id, timestamp);
CREATE INDEX idx_audit_timestamp ON audit_log(timestamp);
```

---

## 5. ROLES Y PERMISOS (RBAC)

### 5.1 Matriz de permisos por módulo

| Módulo | DC | SUP | COORD | ADMIN | RH | NOM | VENTAS | LOVE | LOG |
|--------|:--:|:---:|:-----:|:-----:|:--:|:---:|:------:|:----:|:---:|
| Mi Día / Check-in | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Mis Ventas (captura) | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Love ISDIN (registro) | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Solicitudes (crear) | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Bandeja validación | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Visitas a tienda | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Validar ventas | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Aprobaciones 2do nivel | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Monitoreo supervisores | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Catálogos maestros | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Gestión usuarios | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Asignaciones | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Alta/Baja empleados | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ |
| Expediente digital | ❌ | ❌ | ❌ | 🔍 | ✅ | ❌ | ❌ | ❌ | ❌ |
| Periodos nómina | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ |
| Pre-nómina / Cierre | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ |
| Cuotas mensuales | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ✅ | ❌ | ❌ |
| Love ISDIN (admin) | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ | ❌ |
| Envíos / Activos | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ✅ |
| Auditoría | ❌ | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |

> ✅ = Acceso completo | 🔍 = Solo lectura | ❌ = Sin acceso

### 5.2 Regla de visibilidad

- **DC**: Solo ve sus propios datos.
- **SUP**: Solo ve datos de promotores a su cargo y tiendas de su zona.
- **COORD**: Ve datos de supervisores y promotores de sus zonas.
- **ADMIN/GOD**: Ve todo (filtrado por tenant).

### 5.3 Formato de username

`PREFIJO-NUMERO_EMPLEADO` donde PREFIJO ∈ {DC, SUP, COORD, ADMIN, RH, NOM, VENTAS, LOVE, LOG}.

> [!IMPORTANT]
> **Al cambiar de rol, se actualiza el prefijo del username.** Ejemplo: si DC-12345 es promovido a SUP, su username cambia a SUP-12345. El sistema debe manejar este cambio automáticamente al modificar el rol del empleado, y registrar el cambio en la bitácora de auditoría.

---

## 6. MÓDULOS FUNCIONALES

### 6.1 Módulo Promotor DC (9 submódulos)

1. **Mi Día**: Asignación actual, tienda, horario, botones de acción.
2. **Check-in/out**: Selfie + GPS + misión antifraude.
3. **Mis Ventas**: Captura por producto/cantidad → estado PENDIENTE.
4. **Love ISDIN (registro)**: Correo + foto opcional → contador diario.
5. **Mi Progreso**: Meta, ventas, bono proyectado, Love acumulado.
6. **Solicitudes**: Vacaciones, permisos, incapacidades.
7. **Comunicados**: Bandeja de mensajes institucionales.
8. **Mi Historia**: Calendario de asistencias + historial de pagos.
9. **Modo Offline**: Cola FIFO, compresión de imágenes, sync automática.

### 6.2 Módulo Supervisor (7 submódulos)

1. **Tablero Home**: Cobertura de hoy, excepciones, pendientes.
2. **Plan Ruta Semanal**: Declarar visitas planeadas por día/tienda.
3. **Ejecutar Visita**: Selfie con DC, checklist configurable, reporte desabasto.
4. **Bandeja Pendientes**: Validar asistencias, solicitudes, incidencias, desabasto.
5. **Mi Equipo**: Ficha de cada DC (asistencias, ventas, solicitudes).
6. **Mi Desempeño**: Cumplimiento ruta, calidad visitas, tiempo respuesta.
7. **Comunicaciones**: Mensajes + notificaciones del sistema.

### 6.3 Módulo Coordinador (7 submódulos)

1. **Tablero Nacional**: Mapa/lista de zonas con semáforo (verde/amarillo/rojo).
2. **Aprobación Rutas/Visitas**: Validar calidad de supervisión.
3. **Autorizaciones 2do Nivel**: Vacaciones, cambios tienda, ajustes especiales.
4. **Monitoreo Supervisores**: Ranking, cumplimiento, tiempo respuesta.
5. **Incidencias Graves**: Fraude, accidentes, quejas formales.
6. **Reportes Ejecutivos**: Consolidados por zona, exportables.
7. **Comunicación**: Canal con supervisores.

### 6.4 Módulo Admin/GOD (8 submódulos)

1. **Tablero Ejecutivo**: Salud del sistema, alertas, métricas.
2. **Gestión Usuarios**: CRUD con formato username, asignación de roles.
3. **Catálogos Maestros**: Tiendas, cadenas, productos, zonas, misiones.
4. **Asignaciones**: Carga mensual, puntuales, por segmentos.
5. **Cuotas Mensuales**: Definir cuota por tienda/mes.
6. **Horarios PDV**: Configurar por cadena, día, semana (caso San Pablo).
7. **Comunicación Institucional**: Mensajes a todos los roles.
8. **Configuración del Sistema**: Tolerancias, geocercas, reglas generales.

### 6.5 Módulo RH (10 submódulos)

1. **Tablero RH**: Activos, pre-altas, bajas, documentos por vencer.
2. **Reclutamiento**: Vacantes, candidatos, entrevistas, ofertas.
3. **Alta de Empleados**: Pre-alta → checklist docs → alta completa.
4. **Expediente Digital**: Carpetas por tipo de documento, versionado.
5. **Incidencias RH**: Vacaciones, incapacidades, permisos, suspensiones.
6. **Baja de Empleados**: Checklist de salida, finiquito, revocación acceso.
7. **Contratos**: Renovaciones, anexos, alertas de vencimiento.
8. **Reportes**: Plantilla, rotación, ausentismo, vacaciones.
9. **Comunicación**: Avisos de RH a empleados.
10. **Asistente IA (OCR)**: Lectura de INE, CURP, RFC con validación cruzada.

### 6.6 Módulo Nómina (8 submódulos)

1. **Tablero**: Periodo actual, alertas, próximos cierres.
2. **Periodos**: Configuración quincenal/semanal/mensual, estados.
3. **Pre-nómina en Vivo**: Vista dinámica con cálculos en tiempo real.
4. **Cálculo y Cierre**: Validaciones pre-cierre, cálculo final, snapshot.
5. **Ajustes Post-Cierre (Ledger)**: Correcciones sin reescribir historia.
6. **Configuración**: Conceptos, fórmulas, regla 3=1, tabuladores.
7. **Reportes**: Recibos, pólizas, dispersión bancaria.
8. **Comunicación**: Avisos de pago.

### 6.7 Módulo Ventas (7 submódulos)

1. **Tablero**: Ventas totales, cumplimiento, top promotores/tiendas.
2. **Consolidación**: Captura → validación SUP → resúmenes diarios.
3. **Metas Individuales**: Cuota PDV → diaria → DC según peso/días.
4. **Cumplimiento y Bonos**: % cumplimiento, tabulador, proyección.
5. **Integración Nómina**: Envío automático de bonos calculados.
6. **Reportes**: Por promotor, tienda, zona, producto.
7. **Comunicación**: Mensajes de ventas a campo.

### 6.8 Módulo Love ISDIN (7 submódulos)

1. **Tablero**: Actividad hoy, acumulado mes, top 5, alertas fraude.
2. **Gestión QR**: Asignar, reasignar, desactivar códigos.
3. **Monitoreo en Vivo**: Feed de registros, filtros, detalle.
4. **Alertas Fraude**: Correos repetidos, picos, horarios, patrones.
5. **Excepciones**: Bandeja de solicitudes, aprobar/rechazar.
6. **Reportes**: Actividad, por promotor, para ISDIN, excepciones.
7. **Comunicación**: Mensajes sobre el programa.

### 6.9 Módulo Logística (6 submódulos)

1. **Tablero**: Pendientes, en tránsito, recibidos, devoluciones.
2. **Envíos**: Crear, artículos, evidencia, estados, guía.
3. **Recepciones**: Al recibir el producto → Botón "Recibido" + Foto obligatoria de lo recibido + Firma con dedo en canvas. Si hay incidencia (faltante, daño), se abre reporte con evidencia.
4. **Activos**: Asignación tablets/uniformes, devolución en baja.
5. **Reportes**: Historial por tienda, incidencias, activos.
6. **Comunicación**: Avisos de envíos.

---

## 7. FLUJOS DE APROBACIÓN

### 7.1 Vacaciones

```
DC → ENVIADA → [SUP aprueba] → APROBADA_SUP → [COORD aprueba] → APROBADA_COORD → [RH formaliza] → REGISTRADA_RH
                [SUP rechaza] → RECHAZADA_SUP (fin)
                                [COORD rechaza] → RECHAZADA_COORD (fin)
```
- **Tiempo máximo por nivel**: 48h (configurable). Recordatorios automáticos.
- **Cancelación**: DC puede cancelar antes de APROBADA_COORD.

### 7.2 Incapacidades

```
DC → ENVIADA → [SUP valida doc] → VALIDADA_SUP → [RH recibe doc] → DOCUMENTO_RECIBIDO_RH → [RH formaliza] → REGISTRADA_RH
```
- Foto de documento obligatoria. Anula faltas/retardos en esas fechas.

### 7.3 Permisos

```
DC → ENVIADA → [SUP aprueba] → APROBADA_SUP → (si >1 día o sin goce) → [COORD] → APROBADA_COORD → [RH si sin goce] → REGISTRADA_RH
```

### 7.4 Cambio de Tienda

```
SUP propone → ENVIADA → [COORD aprueba] → APROBADA_COORD → [Sistema/Admin ejecuta] → EJECUTADA
```
- Solo afecta días futuros. Effective-dated.

### 7.5 Ajuste de Nómina

```
Solicitante → SOLICITADA → [Nómina revisa] → EN_REVISION → (si >$500) → [COORD/Admin autoriza] → AUTORIZADA → PROCESADA
```
- Se paga en el siguiente periodo como concepto separado.

### 7.6 Excepciones Love ISDIN

```
DC solicita → EXCEPCION_SOLICITADA → [Admin Love revisa] → APROBADA / RECHAZADA
```
- Tiempo máximo: 24h.

---

## 8. REGLAS DE NEGOCIO CRÍTICAS

### 8.1 Asistencia

| Regla | Detalle |
|-------|---------|
| Ventana check-in | 30 min antes → 1 hora después de hora esperada |
| Ventana check-out | 1 hora antes → 3 horas después de hora esperada |
| Geocerca | Radio configurable por PDV (default **100m**) |
| Selfie | Obligatoria, desde cámara (no galería), con sello hora |
| Misión antifraude | Instrucción aleatoria del catálogo antes de selfie |
| Sin asignación | Permite check-in como FUERA_DE_PLAN con alerta al SUP |
| Sin check-in | No puede hacer check-out |
| Sin ventas confirmadas | No puede hacer check-out |
| Regla 3=1 | 3 retardos no justificados en un mes = 1 falta administrativa |
| Estado final día | Prioridad: Incidencia RH > Registros > Falta por defecto |

### 8.2 Asignaciones

| Regla | Detalle |
|-------|---------|
| Prioridad | Bloqueos > Puntual > Segmento > Mensual base |
| Cambios | Solo hacia adelante (effective-dated) |
| Peso cobertura | Suma por PDV/día ≤ 1.0 |
| Días no activos | Cancelan asignaciones de ese día; no se descuenta al DC |
| Generación diaria | Automática al crear asignación mensual (solo días activos PDV) |

### 8.3 Horarios (Jerarquía de resolución)

1. Horario del evento/asignación puntual
2. Horario del segmento
3. Horario específico de la tienda para esa fecha
4. Horario por cadena + día de semana
5. Horario estándar de la cadena
6. Horario global de la agencia (fallback)

**Caso especial San Pablo**: Horarios por semana y por tienda. Carga vía Excel o plantillas semanales (Semana A, B).

### 8.4 Ventas

| Regla | Detalle |
|-------|---------|
| Estado inicial | PENDIENTE al capturar |
| Validación | Solo SUP puede validar → VALIDADA |
| Solo validadas cuentan | Para meta y bono |
| Precio | Del catálogo vigente; si es manual, alerta |
| Conflicto | Venta en PDV sin asignación = CONFLICTO |
| Corte | Ventas pendientes al cierre de periodo no cuentan |

---

## 9. FÓRMULAS DE BONOS Y COMISIONES

### 9.1 Bono de Productividad

```
% Cumplimiento = (Ventas validadas mes / Meta mes) × 100

Si % < 60%       → Bono = $0
Si 60% ≤ % ≤ 119% → Bono = Bono_Base_Estado × (% / 100)
Si % ≥ 120%       → Bono = Bono_Topado_Estado
```

**Tabla por estado:**

| Estado | Bono Base (100%) | Bono Topado (≥120%) |
|--------|:----------------:|:-------------------:|
| CDMX / AGS / EDO MEX / GTO / JAL / NL / OAX / PUE / QRO / VER | $5,314.84 | $6,377.81 |
| BCN | $7,386.69 | $8,864.03 |
| MOR / SIN / SON / TAM / YUC / SALTILLO | $6,148.17 | $7,377.80 |
| *Estado no listado* | Se toma como CDMX | Se toma como CDMX |

### 9.2 Bono Love ISDIN

```
Bono = Registros_válidos × Precio_por_registro

Precio según tramo:
  0-9 registros   → $0
  10-20 registros  → $30/registro
  21-30 registros  → $35/registro
  31-40 registros  → $40/registro
  41-50 registros  → $45/registro
  51+ registros    → $50/registro
```

> [!NOTE]
> El precio por registro se aplica a **todos** los registros del mes (no solo los del tramo). El tramo se determina por el total mensual.

### 9.3 Cálculo de cuota individual

```
Cuota mensual PDV = Definida por Admin
Cuota diaria PDV = Cuota mensual / Días activos del mes
Cuota diaria DC = Cuota diaria PDV × Peso de cobertura
Meta mensual DC = Σ(Cuota diaria DC) de todos sus días trabajados
```

---

## 10. OPTIMIZACIÓN Y RENDIMIENTO

### 10.1 Cliente (PWA)

| Estrategia | Implementación |
|------------|----------------|
| Carga solo HOY | Por defecto, solo datos del día actual |
| Delta sync | `updated_at` + version, solo cambios desde última sync |
| Cache catálogos | Guardar localmente con versión, verificar al abrir |
| Cola outbox | FIFO: texto primero, fotos después (Wi-Fi) |
| Compresión fotos | Thumb: 150×150 @60%; Estándar: 1024×768 @80%; formato WebP |
| Límite storage | 50 MB máx en IndexedDB (LRU para purga) |
| Thumbnails en listas | Solo `thumb_url`, `full_url` bajo demanda |

### 10.2 Servidor

| Estrategia | Implementación |
|------------|----------------|
| Resúmenes precalculados | Triggers actualizan tablas de summary |
| Paginación | Todas las listas: `page` + `limit` (default 20) |
| Campos selectivos | `?select=id,name,role` en Supabase |
| Compresión HTTP | Gzip/Brotli obligatorio |
| Rate limiting | 10 req/min por DC, 30 req/min por SUP |
| WebSockets selectivos | Solo roles operativos (DC, SUP) |
| Batch nocturno | Recálculos pesados a las 2:00 AM |
| Object Storage | Fotos en Supabase Storage (no en DB) |

### 10.3 Retención de archivos

| Tipo | Retención |
|------|-----------|
| Evidencias check-in | 3 meses |
| Registros Love | 1 año |
| Expedientes empleado | Activo + 5 años post-baja |
| Nómina/recibos | 5 años (fiscal) |
| Logs auditoría | 2 años |
| Thumbnails | 30 días sin acceso → eliminar |

---

## 11. SEGURIDAD Y PRIVACIDAD

### 11.1 Cifrado

- **En tránsito**: TLS 1.2+ obligatorio (HTTPS) via Cloudflare.
- **En reposo**: Cifrado disco (LUKS), campos sensibles con AES-256 (CURP, RFC, NSS, cuentas bancarias).
- **Contraseñas**: Hash + salt (bcrypt/argon2), nunca reversible.
- **Claves**: En variables de entorno o Vault; rotación periódica; nunca en código.

### 11.2 Autenticación

- Login con username (PREFIJO-NUM) + contraseña.
- Cambio obligatorio de contraseña en primer inicio.
- **Política de contraseña**: Mínimo 8 caracteres, al menos 1 mayúscula, al menos 1 número.
- **Bloqueo**: Tras 5 intentos fallidos, bloqueo temporal de 15 minutos.
- **Tolerancia de retardo estándar**: 5 minutos (configurable por cadena/PDV).
- Sesiones con expiración por inactividad.

#### 11.2.1 Autenticación de Dos Factores (2FA) — DESCARTADO para v1

> [!NOTE]
> **¿Qué es 2FA?** La Autenticación de Dos Factores agrega una segunda capa de seguridad al login. Además de tu contraseña ("algo que sabes"), necesitas un segundo factor: "algo que tienes" (tu celular). En la práctica, después de ingresar tu contraseña, el sistema te pide un **código de 6 dígitos** que cambia cada 30 segundos. Este código se genera en una app como Google Authenticator o Microsoft Authenticator en el celular del usuario.
>
> **¿Para qué sirve?** Si alguien roba o adivina tu contraseña, NO puede entrar porque no tiene tu celular para generar el código. Es la misma tecnología que usan los bancos cuando te mandan un código por SMS antes de hacer una transferencia.
>
> **¿Por qué se descarta en v1?** Agrega complejidad al proceso de login (especialmente para promotores de campo que ya tienen muchos pasos). Se puede implementar en v2 como opcional para roles administrativos (Admin, RH, Nómina) que manejan datos sensibles y financieros.

### 11.3 RLS (Row Level Security)

```sql
-- Ejemplo: DC solo ve sus propios check-ins
CREATE POLICY dc_own_checkins ON check_ins
  FOR SELECT USING (dc_id = auth.uid());

-- SUP ve check-ins de su equipo
CREATE POLICY sup_team_checkins ON check_ins
  FOR SELECT USING (
    dc_id IN (SELECT id FROM employees WHERE supervisor_id = auth.uid())
  );

-- Todos filtran por tenant
CREATE POLICY tenant_isolation ON check_ins
  FOR ALL USING (tenant_id = (SELECT tenant_id FROM users WHERE id = auth.uid()));
```

### 11.4 Cumplimiento LFPDPPP

- Aviso de privacidad en la app (aceptación registrada con versión + timestamp).
- Derechos ARCO: Acceso, Rectificación, Cancelación, Oposición.
- Consentimiento explícito al alta del empleado.
- Registro de consentimientos (fecha, versión, IP).

---

## 12. AUDITORÍA GLOBAL

### 12.1 Eventos auditados

| Categoría | Eventos |
|-----------|---------|
| Usuarios | Creación, cambio rol, bloqueo, cambio contraseña, login fallido |
| Empleados | Alta, modificación datos, cambio puesto/salario, baja |
| Asignaciones | Creación/modificación, cambios tienda, días no activos |
| Asistencias | Aprobación/rechazo excepciones, justificación faltas, regla 3=1 |
| Ventas/Bonos | Validación/rechazo ventas, cálculo bonos, ajustes manuales |
| Love ISDIN | Excepciones aprobadas/rechazadas, confirmación fraude |
| Nómina | Apertura/cierre periodos, ajustes pre/post cierre, exportaciones |
| Catálogos | CRUD de tiendas, productos, roles, tabuladores |
| Configuración | Cambios en parámetros del sistema |

### 12.2 Reglas

- **Inmutable**: Los registros no se pueden modificar ni eliminar.
- **Conservación**: Mínimo 2 años.
- **Acceso**: Solo Admin (y roles muy específicos).
- **Rendimiento**: Indexada por (entity_type, entity_id), (user_id, timestamp), (timestamp). Particionada por fecha si crece mucho.

---

## 13. CONTINGENCIA Y BACKUPS

### 13.1 Backups

| Tipo | Frecuencia | Retención |
|------|------------|-----------|
| DB completa | Diario | 7 días (diarios), 4 semanas (semanales), 6 meses (mensuales) |
| Object Storage | Diario | Igual |
| Configuración servidor | Cada cambio | Indefinido |

- Almacenar en ubicación diferente al servidor principal.
- Cifrados. Prueba de restauración mensual.

### 13.2 Plan de recuperación

1. Identificar incidente → 2. Detener sistema → 3. Seleccionar backup limpio → 4. Restaurar DB → 5. Restaurar archivos → 6. Verificar integridad → 7. Reanudar → 8. Comunicar.

### 13.3 Offline ante caída

- PWA sigue operando con datos locales.
- Formulario de respaldo (Excel) para acciones críticas de Admin/RH/Nómina.
- Canal alternativo de comunicación (WhatsApp/Telegram).

---

## 14. ONBOARDING DE EMPLEADOS

### Checklist automático post-alta

| Tarea | Responsable | Plazo |
|-------|------------|-------|
| Entrega credencial/gafete | RH/Logística | Antes del primer día |
| Entrega uniforme | Logística | Antes del primer día |
| Entrega tablet/dispositivo | Logística | Antes del primer día |
| Asignación de tienda | Admin | Antes del primer día |
| Creación usuario + primer login | Admin | Antes del primer día |
| Aceptación políticas + aviso privacidad | Empleado (app) | Primer día |
| Capacitación inicial | Supervisor | Primera semana |
| Contrato firmado en expediente | RH | Primera semana |
| Alta en Love ISDIN (QR) | RH/Supervisor | Primer día |

- Semáforo visual: 🟢 completa, 🟡 pendiente, 🔴 vencida.
- Recordatorios automáticos al responsable si se acerca el plazo.

---

## 15. DASHBOARDS POR ROL

### 15.1 DC — "Mi Progreso"
Mi Día (tienda, horario, botones) | Meta del mes (barra progreso) | Ventas acumuladas | Bono productividad proyectado | Bono Love proyectado | Registros Love (contador + mini gráfica) | Próximos 3-5 días

### 15.2 SUP — "Control de mi Equipo"
Cobertura hoy (dona) | Pendientes (contadores) | Rendimiento equipo (tabla con % meta, bono, Love, asistencias) | Cumplimiento ruta propio | Alertas promotores bajo rendimiento

### 15.3 COORD — "Visión por Zonas"
Mapa/lista zonas (semáforos) | Ranking supervisores | Cobertura nacional | Pendientes 2do nivel | Ventas consolidadas | Love por zona

### 15.4 RH — "Vida del Personal"
Activos hoy | Pre-altas pendientes | Bajas en proceso | Incidencias por formalizar | Documentos por vencer | Rotación

### 15.5 Nómina — "Estado de la Nómina"
Periodo actual (barra) | Alertas pre-nómina | Próximos cierres | Último periodo cerrado | Ajustes pendientes | Costo por zona

### 15.6 Ventas — "Desempeño Comercial"
Ventas totales vs meta | Cumplimiento por zona | Top 10 promotores | Top 10 tiendas | Evolución diaria | Distribución bonos

### 15.7 Admin — "Centro de Mando"
Salud sistema | Alertas críticas | Pendientes alto nivel | Métricas operación | Auditoría reciente | Comunicaciones

**Principios**: Máximo 6-8 elementos, jerarquía visual (importante arriba y grande), drill-down clickeable, actualización periódica, exportación a PDF.

---

## 16. MULTITENANT

### Estrategia: tenant_id en todas las tablas

- Tabla `tenants` con id, nombre, config (JSONB), estado.
- Todas las tablas de negocio incluyen `tenant_id` obligatorio.
- RLS automático filtra por tenant del usuario logueado.
- Configuración de bonos/reglas almacenada en JSONB del tenant (no en código).

**Versión inicial**: Un solo tenant (Agencia ISDIN). Estructura lista para escalar.

---

## 17. DECISIONES DEL STAKEHOLDER (Resueltas 2026-02-19)

> [!NOTE]
> Todas las decisiones pendientes fueron resueltas por el stakeholder el 19 de febrero de 2026.

| # | Tema | Decisión | Estado |
|---|------|----------|--------|
| 1 | **Backend** | **Supabase** confirmado. RLS, Auth, Realtime nativos. | ✅ Definido |
| 2 | **Chat interno** | **NO**. Se implementará un **sistema de mensajes institucionales + tickets** (no chat real-time). Cada rol tiene bandeja de mensajes; escalamiento vía tickets con estados (abierto, en progreso, resuelto). | ✅ Definido |
| 3 | **Integración bancaria** | **EN DESARROLLO** — Se dejará la estructura preparada pero no se implementará en v1. Se definirá formato de exportación TXT/CSV cuando se identifique el banco del cliente. | ⏳ Diferido v2 |
| 4 | **Integración contable** | **EN DESARROLLO** — Pólizas contables diferidas. Se preparará la estructura de conceptos para mapeo futuro. | ⏳ Diferido v2 |
| 5 | **Love ISDIN cálculo externo** | **EN DESARROLLO** — Cálculo interno en v1 (basado en registros propios). Integración con datos externos de ISDIN diferida. | ⏳ Diferido v2 |
| 6 | **OCR/IA** | **Tesseract.js** (procesamiento en el cliente, sin costo de API). Alternativa gratuita que funciona directo en el navegador/PWA sin enviar datos a servidores externos. | ✅ Definido |
| 7 | **2FA** | **DESCARTADO para v1**. Se explicó al stakeholder (ver sección 11.2.1). Se considerará para v2 en roles administrativos. | ❌ Descartado v1 |
| 8 | **Firma digital en recepciones** | **Botón "Recibido" + Foto obligatoria + Firma con dedo en canvas**. Triple evidencia: confirmación, foto de lo recibido, y firma del receptor. | ✅ Definido |
| 9 | **Tolerancia de retardo** | **5 minutos** (configurable por cadena/PDV). | ✅ Definido |
| 10 | **Radio geocerca default** | **100 metros** (configurable por PDV). | ✅ Definido |
| 11 | **Política de contraseñas** | Mín. 8 chars, 1 mayúscula, 1 número. **Bloqueo tras 5 intentos por 15 min.** | ✅ Definido |
| 12 | **Cambio de username al cambiar rol** | **SÍ**, se actualiza el prefijo automáticamente. Ej: DC-12345 → SUP-12345 al ser promovido. Se registra en auditoría. | ✅ Definido |

---

> **Fin del documento.** Este documento sirve como blueprint para el desarrollo de BETEELE APP. Cada módulo y regla de negocio debe implementarse respetando las reglas descritas. Cualquier desviación debe documentarse como ADR (Architecture Decision Record).
