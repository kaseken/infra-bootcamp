-- Local only. Mirrors production, where the API logs in as its own identity
-- with DML privileges granted by `app migrate`, and the migrator owns the schema.
CREATE ROLE api LOGIN PASSWORD 'api';
