package main

import (
	"context"
	_ "embed"
	"errors"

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

// Migrate creates the schema. It is idempotent and run by the migrate
// command (a Kubernetes Job before each sync), not by the server.
func (s *PostgresStore) Migrate(ctx context.Context) error {
	_, err := s.pool.Exec(ctx, schema)
	return err
}

func (s *PostgresStore) List(ctx context.Context) ([]Item, error) {
	rows, err := s.pool.Query(ctx, `SELECT id, name, created_at, updated_at FROM items ORDER BY id`)
	if err != nil {
		return nil, err
	}
	return pgx.CollectRows(rows, pgx.RowToStructByPos[Item])
}

func (s *PostgresStore) Get(ctx context.Context, id int64) (Item, error) {
	return s.one(ctx, `SELECT id, name, created_at, updated_at FROM items WHERE id = $1`, id)
}

func (s *PostgresStore) Create(ctx context.Context, name string) (Item, error) {
	return s.one(ctx, `INSERT INTO items (name) VALUES ($1) RETURNING id, name, created_at, updated_at`, name)
}

func (s *PostgresStore) Update(ctx context.Context, id int64, name string) (Item, error) {
	return s.one(ctx, `UPDATE items SET name = $2, updated_at = now() WHERE id = $1
		RETURNING id, name, created_at, updated_at`, id, name)
}

func (s *PostgresStore) Delete(ctx context.Context, id int64) error {
	tag, err := s.pool.Exec(ctx, `DELETE FROM items WHERE id = $1`, id)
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
