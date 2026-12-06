package main

import (
	"context"
	_ "embed"
	"errors"
	"fmt"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

//go:embed schema.sql
var schema string

type PostgresStore struct {
	pool *pgxpool.Pool
}

func NewPostgresStore(pool *pgxpool.Pool) *PostgresStore {
	return &PostgresStore{pool: pool}
}

func (s *PostgresStore) Ping(ctx context.Context) error {
	return s.pool.Ping(ctx)
}

// Migrate runs as the migration identity, which owns the app schema. The API
// identity receives DML privileges only, including for future schema changes.
func (s *PostgresStore) Migrate(ctx context.Context, runtimeUser string) error {
	if runtimeUser == "" {
		return errors.New("RUNTIME_DB_USER is required for migration")
	}
	tx, err := s.pool.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx)
	if _, err := tx.Exec(ctx, "SELECT pg_advisory_xact_lock(104729)"); err != nil {
		return err
	}
	if _, err := tx.Exec(ctx, schema); err != nil {
		return err
	}
	user := pgx.Identifier{runtimeUser}.Sanitize()
	grants := []string{
		"REVOKE ALL ON SCHEMA app FROM PUBLIC",
		fmt.Sprintf("GRANT USAGE ON SCHEMA app TO %s", user),
		fmt.Sprintf("GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA app TO %s", user),
		fmt.Sprintf("GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA app TO %s", user),
		fmt.Sprintf("ALTER DEFAULT PRIVILEGES IN SCHEMA app GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO %s", user),
		fmt.Sprintf("ALTER DEFAULT PRIVILEGES IN SCHEMA app GRANT USAGE, SELECT ON SEQUENCES TO %s", user),
	}
	for _, statement := range grants {
		if _, err := tx.Exec(ctx, statement); err != nil {
			return err
		}
	}
	return tx.Commit(ctx)
}

func (s *PostgresStore) List(ctx context.Context) ([]Item, error) {
	rows, err := s.pool.Query(ctx, `SELECT id, name, created_at, updated_at FROM app.items ORDER BY id`)
	if err != nil {
		return nil, err
	}
	return pgx.CollectRows(rows, pgx.RowToStructByPos[Item])
}

func (s *PostgresStore) Get(ctx context.Context, id int64) (Item, error) {
	return s.one(ctx, `SELECT id, name, created_at, updated_at FROM app.items WHERE id = $1`, id)
}

func (s *PostgresStore) Create(ctx context.Context, name string) (Item, error) {
	return s.one(ctx, `INSERT INTO app.items (name) VALUES ($1) RETURNING id, name, created_at, updated_at`, name)
}

func (s *PostgresStore) Update(ctx context.Context, id int64, name string) (Item, error) {
	return s.one(ctx, `UPDATE app.items SET name = $2, updated_at = now() WHERE id = $1
		RETURNING id, name, created_at, updated_at`, id, name)
}

func (s *PostgresStore) Delete(ctx context.Context, id int64) error {
	tag, err := s.pool.Exec(ctx, `DELETE FROM app.items WHERE id = $1`, id)
	if err != nil {
		return err
	}
	if tag.RowsAffected() == 0 {
		return ErrNotFound
	}
	return nil
}

func (s *PostgresStore) one(ctx context.Context, sql string, args ...any) (Item, error) {
	rows, err := s.pool.Query(ctx, sql, args...)
	if err != nil {
		return Item{}, err
	}
	item, err := pgx.CollectExactlyOneRow(rows, pgx.RowToStructByPos[Item])
	if errors.Is(err, pgx.ErrNoRows) {
		return Item{}, ErrNotFound
	}
	return item, err
}
