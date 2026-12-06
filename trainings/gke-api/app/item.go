package main

import (
	"context"
	"errors"
	"time"
)

type Item struct {
	ID        int64     `json:"id"`
	Name      string    `json:"name"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

var ErrNotFound = errors.New("item not found")

// Store persists items. The production implementation is PostgresStore.
type Store interface {
	Ping(ctx context.Context) error
	List(ctx context.Context) ([]Item, error)
	Get(ctx context.Context, id int64) (Item, error)
	Create(ctx context.Context, name string) (Item, error)
	Update(ctx context.Context, id int64, name string) (Item, error)
	Delete(ctx context.Context, id int64) error
}
