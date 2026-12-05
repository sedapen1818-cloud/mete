-- Sprint 1 çekirdek şema (VERI_SOZLUGU.md'den sadeleştirilmiş alt küme).
-- companies/branches/package tabloları sonraki sprintlerde eklenecek.

CREATE SCHEMA IF NOT EXISTS app;

CREATE OR REPLACE FUNCTION app.current_tenant_id() RETURNS uuid
LANGUAGE sql STABLE AS $$
  SELECT nullif(current_setting('app.tenant_id', true), '')::uuid
$$;

CREATE TABLE users (
  id uuid PRIMARY KEY,
  email text NOT NULL UNIQUE,
  display_name text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  row_version bigint NOT NULL DEFAULT 1 CHECK (row_version > 0)
);

CREATE TABLE tenants (
  id uuid PRIMARY KEY,
  slug text NOT NULL UNIQUE,
  status text NOT NULL CHECK (status IN ('active','suspended','closed')),
  policy_epoch bigint NOT NULL DEFAULT 1 CHECK (policy_epoch > 0),
  entitlements jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid REFERENCES users(id),
  updated_at timestamptz NOT NULL DEFAULT now(),
  updated_by uuid REFERENCES users(id),
  row_version bigint NOT NULL DEFAULT 1 CHECK (row_version > 0)
);

CREATE TABLE customers (
  tenant_id uuid NOT NULL REFERENCES tenants(id),
  id uuid NOT NULL,
  display_name text NOT NULL,
  contact_envelope jsonb NOT NULL DEFAULT '{}'::jsonb,
  external_code text,
  created_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid REFERENCES users(id),
  updated_at timestamptz NOT NULL DEFAULT now(),
  updated_by uuid REFERENCES users(id),
  row_version bigint NOT NULL DEFAULT 1 CHECK (row_version > 0),
  deleted_at timestamptz,
  PRIMARY KEY (tenant_id, id)
);
CREATE INDEX customers_updated_idx ON customers (tenant_id, updated_at, id);

CREATE TABLE projects (
  tenant_id uuid NOT NULL REFERENCES tenants(id),
  id uuid NOT NULL,
  customer_id uuid NOT NULL,
  code text NOT NULL,
  name text NOT NULL,
  status text NOT NULL CHECK (status IN ('draft','active','closed','archived')),
  created_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid REFERENCES users(id),
  updated_at timestamptz NOT NULL DEFAULT now(),
  updated_by uuid REFERENCES users(id),
  row_version bigint NOT NULL DEFAULT 1 CHECK (row_version > 0),
  deleted_at timestamptz,
  PRIMARY KEY (tenant_id, id),
  UNIQUE (tenant_id, code),
  FOREIGN KEY (tenant_id, customer_id) REFERENCES customers(tenant_id, id)
);
CREATE INDEX projects_customer_idx ON projects (tenant_id, customer_id);
CREATE INDEX projects_updated_idx ON projects (tenant_id, updated_at, id);

CREATE TABLE project_items (
  tenant_id uuid NOT NULL REFERENCES tenants(id),
  id uuid NOT NULL,
  project_id uuid NOT NULL,
  label text NOT NULL,
  product_family text NOT NULL CHECK (product_family IN ('pvc_window','railing')),
  created_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid REFERENCES users(id),
  updated_at timestamptz NOT NULL DEFAULT now(),
  updated_by uuid REFERENCES users(id),
  row_version bigint NOT NULL DEFAULT 1 CHECK (row_version > 0),
  deleted_at timestamptz,
  PRIMARY KEY (tenant_id, id),
  FOREIGN KEY (tenant_id, project_id) REFERENCES projects(tenant_id, id)
);
CREATE INDEX project_items_project_idx ON project_items (tenant_id, project_id);

-- Değiştirilemez (immutable) ölçü kayıtları.
CREATE TABLE measurement_sets (
  tenant_id uuid NOT NULL REFERENCES tenants(id),
  id uuid NOT NULL,
  item_id uuid NOT NULL,
  accepted_values jsonb NOT NULL,
  observations jsonb NOT NULL DEFAULT '[]'::jsonb,
  confirmed_by uuid REFERENCES users(id),
  confirmed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid REFERENCES users(id),
  schema_version text NOT NULL DEFAULT '1.0.0',
  content_hash char(64) NOT NULL CHECK (content_hash ~ '^[a-f0-9]{64}$'),
  PRIMARY KEY (tenant_id, id),
  CHECK ((confirmed_by IS NULL) = (confirmed_at IS NULL)),
  FOREIGN KEY (tenant_id, item_id) REFERENCES project_items(tenant_id, id)
);
CREATE INDEX measurement_sets_item_idx ON measurement_sets (tenant_id, item_id);

-- Satır düzeyi güvenlik (RLS)
ALTER TABLE tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenants FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON tenants
  USING (id = app.current_tenant_id()) WITH CHECK (id = app.current_tenant_id());

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['customers','projects','project_items','measurement_sets'] LOOP
    EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE %I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY tenant_isolation ON %I USING (tenant_id = app.current_tenant_id()) WITH CHECK (tenant_id = app.current_tenant_id())', t);
  END LOOP;
END $$;
