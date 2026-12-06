// Command app serves a CRUD API for items backed by PostgreSQL.
//
//	app            run the HTTP server
//	app migrate    create the schema and exit
//
// The database is configured with the standard libpq environment variables
// (PGHOST, PGPORT, PGUSER, PGDATABASE, ...). On GKE, the Cloud SQL Auth Proxy
// sidecar listens on localhost and logs in with IAM, so no password is set.
//
// Requests other than health checks need the X-API-Key header. The key is read
// from API_KEY_FILE (on GKE, mounted from Secret Manager) or API_KEY (local).
package main

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

func main() {
	slog.SetDefault(slog.New(slog.NewJSONHandler(os.Stdout, nil)))
	if err := run(); err != nil {
		slog.Error("exiting", "error", err)
		os.Exit(1)
	}
}

func run() error {
	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	// Empty connection string: settings come from PG* environment variables.
	config, err := pgxpool.ParseConfig("")
	if err != nil {
		return err
	}
	// Keep two replicas and a migration Job within the small DB's connection budget.
	config.MaxConns = 4
	pool, err := pgxpool.NewWithConfig(ctx, config)
	if err != nil {
		return err
	}
	defer pool.Close()
	store := NewPostgresStore(pool)

	if len(os.Args) > 1 && os.Args[1] == "migrate" {
		migrationCtx, cancel := context.WithTimeout(ctx, 2*time.Minute)
		defer cancel()
		if err := waitForDatabase(migrationCtx, pool); err != nil {
			return err
		}
		if err := store.Migrate(migrationCtx, os.Getenv("RUNTIME_DB_USER")); err != nil {
			return err
		}
		slog.Info("schema is up to date")
		return nil
	}
	keys, err := KeySourceFromEnv()
	if err != nil {
		return err
	}
	return serve(ctx, RequireAPIKey(keys, NewHandler(store)))
}

func waitForDatabase(ctx context.Context, pool *pgxpool.Pool) error {
	ticker := time.NewTicker(2 * time.Second)
	defer ticker.Stop()
	for {
		if err := pool.Ping(ctx); err == nil {
			return nil
		}
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-ticker.C:
		}
	}
}

// serve runs the server until ctx is canceled (SIGTERM from Kubernetes), then
// stops accepting requests and lets in-flight requests finish.
func serve(ctx context.Context, handler http.Handler) error {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	srv := &http.Server{
		Addr:              ":" + port,
		Handler:           handler,
		ReadHeaderTimeout: 10 * time.Second,
	}

	errCh := make(chan error, 1)
	go func() {
		slog.Info("listening", "addr", srv.Addr)
		errCh <- srv.ListenAndServe()
	}()

	select {
	case err := <-errCh:
		return err
	case <-ctx.Done():
	}

	shutdownCtx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	defer cancel()
	if err := srv.Shutdown(shutdownCtx); err != nil {
		return err
	}
	if err := <-errCh; !errors.Is(err, http.ErrServerClosed) {
		return err
	}
	return nil
}
