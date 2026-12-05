\set ON_ERROR_STOP on

-- EKS supplies db_user through psql -v;
-- Docker Compose defaults to retail_user.
\if :{?db_user}
\else
    \set db_user retail_user
\endif

-- Create only missing databases.
SELECT format('CREATE DATABASE %I', dbname)
FROM (VALUES ('catalogdb'), ('cartdb'), ('orders')) AS databases(dbname)
WHERE NOT EXISTS (
    SELECT 1 FROM pg_database WHERE datname = dbname
)
\gexec

GRANT ALL PRIVILEGES ON DATABASE catalogdb TO :"db_user";
GRANT ALL PRIVILEGES ON DATABASE cartdb TO :"db_user";
GRANT ALL PRIVILEGES ON DATABASE orders TO :"db_user";

\c orders
GRANT ALL ON SCHEMA public TO :"db_user";
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO :"db_user";
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO :"db_user";

\c catalogdb
GRANT ALL ON SCHEMA public TO :"db_user";
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO :"db_user";
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO :"db_user";

\c cartdb
GRANT ALL ON SCHEMA public TO :"db_user";
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO :"db_user";
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO :"db_user";

CREATE TABLE IF NOT EXISTS public.cart_items (
    customer_id VARCHAR(255) NOT NULL,
    item_id     VARCHAR(255) NOT NULL,
    quantity    INTEGER      NOT NULL,
    unit_price  INTEGER      NOT NULL,
    PRIMARY KEY (customer_id, item_id)
);

GRANT ALL ON TABLE public.cart_items TO :"db_user";