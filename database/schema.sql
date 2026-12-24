-- Bouttikki : schéma PostgreSQL (d'après le diagramme de classes D2)
-- SyncOperation n'y figure pas : elle vit uniquement dans l'application.
BEGIN;

CREATE TYPE user_role      AS ENUM ('owner', 'employee');
CREATE TYPE payment_method AS ENUM ('cash', 'mobile_money', 'credit');
CREATE TYPE debt_status    AS ENUM ('unpaid', 'partially_paid', 'paid');
CREATE TYPE repay_method   AS ENUM ('cash', 'mobile_money');

CREATE TABLE shops (
  id         uuid PRIMARY KEY,
  owner_id   uuid NOT NULL,
  name       text NOT NULL,
  address    text,
  phone      text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE users (
  id            uuid PRIMARY KEY,
  shop_id       uuid NOT NULL REFERENCES shops (id),
  name          text NOT NULL,
  phone         text NOT NULL UNIQUE,
  password_hash text NOT NULL,
  role          user_role NOT NULL,
  is_active     boolean NOT NULL DEFAULT true,
  updated_at    timestamptz NOT NULL DEFAULT now()
);

-- Référence croisée : vérifiée à la fin de la transaction
ALTER TABLE shops ADD CONSTRAINT shops_owner_fk
  FOREIGN KEY (owner_id) REFERENCES users (id) DEFERRABLE INITIALLY DEFERRED;

CREATE TABLE clients (
  id         uuid PRIMARY KEY,
  shop_id    uuid NOT NULL REFERENCES shops (id),
  name       text NOT NULL,
  phone      text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE products (
  id              uuid PRIMARY KEY,
  shop_id         uuid NOT NULL REFERENCES shops (id),
  name            text NOT NULL,
  purchase_price  integer NOT NULL CHECK (purchase_price >= 0),
  sale_price      integer NOT NULL CHECK (sale_price >= 0),
  stock_qty       integer NOT NULL DEFAULT 0,  -- négatif possible après ventes hors ligne : alerter le propriétaire
  alert_threshold integer NOT NULL DEFAULT 0 CHECK (alert_threshold >= 0),
  is_active       boolean NOT NULL DEFAULT true,
  updated_at      timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE sales (
  id             uuid PRIMARY KEY,  -- généré par l'application
  shop_id        uuid NOT NULL REFERENCES shops (id),
  user_id        uuid NOT NULL REFERENCES users (id),
  client_id      uuid REFERENCES clients (id),
  total          integer NOT NULL CHECK (total >= 0),
  payment_method payment_method NOT NULL,
  created_at     timestamptz NOT NULL,
  synced_at      timestamptz,
  cancelled_at   timestamptz,  -- annulation tracée, jamais de suppression
  cancelled_by   uuid REFERENCES users (id),
  CHECK ((cancelled_at IS NULL) = (cancelled_by IS NULL)),
  CHECK (payment_method <> 'credit' OR client_id IS NOT NULL)
);

CREATE TABLE sale_items (
  id         uuid PRIMARY KEY,
  sale_id    uuid NOT NULL REFERENCES sales (id),
  product_id uuid NOT NULL REFERENCES products (id),
  quantity   integer NOT NULL CHECK (quantity > 0),
  unit_price integer NOT NULL CHECK (unit_price >= 0)
);

CREATE TABLE debts (
  id           uuid PRIMARY KEY,
  sale_id      uuid NOT NULL UNIQUE REFERENCES sales (id),
  client_id    uuid NOT NULL REFERENCES clients (id),
  amount_total integer NOT NULL CHECK (amount_total > 0),
  amount_paid  integer NOT NULL DEFAULT 0
               CHECK (amount_paid >= 0 AND amount_paid <= amount_total),
  status       debt_status NOT NULL DEFAULT 'unpaid',
  updated_at   timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE debt_payments (
  id          uuid PRIMARY KEY,
  debt_id     uuid NOT NULL REFERENCES debts (id),
  amount      integer NOT NULL CHECK (amount > 0),
  method      repay_method NOT NULL,
  paid_at     timestamptz NOT NULL,
  recorded_by uuid NOT NULL REFERENCES users (id)
);

CREATE TYPE momo_provider AS ENUM ('tmoney', 'flooz');
CREATE TYPE momo_status   AS ENUM ('pending', 'confirmed', 'failed');

-- Paiements Mobile Money : liés à une vente OU à un remboursement
CREATE TABLE payments (
  id              uuid PRIMARY KEY,
  sale_id         uuid REFERENCES sales (id),
  debt_payment_id uuid REFERENCES debt_payments (id),
  provider        momo_provider NOT NULL,
  provider_ref    text,  -- référence renvoyée par l'opérateur ou l'agrégateur
  payer_phone     text NOT NULL,
  amount          integer NOT NULL CHECK (amount > 0),
  status          momo_status NOT NULL DEFAULT 'pending',
  created_at      timestamptz NOT NULL DEFAULT now(),
  confirmed_at    timestamptz,
  UNIQUE (provider, provider_ref),  -- évite les doublons de référence
  CHECK (num_nonnulls(sale_id, debt_payment_id) = 1)
);

CREATE INDEX ON payments (sale_id);
CREATE INDEX ON payments (debt_payment_id);
CREATE INDEX ON users (shop_id);
CREATE INDEX ON clients (shop_id);
CREATE INDEX ON products (shop_id, updated_at);
CREATE INDEX ON sales (shop_id, created_at);
CREATE INDEX ON sales (client_id);
CREATE INDEX ON sale_items (sale_id);
CREATE INDEX ON sale_items (product_id);
CREATE INDEX ON debts (client_id);
CREATE INDEX ON debt_payments (debt_id);

COMMIT;
