// Command app serves a CRUD API for items backed by PostgreSQL.
//
//	app            run the HTTP server
//	app migrate    create the schema and exit
//
// The database is configured with the standard libpq environment variables
// (PGHOST, PGPORT, PGUSER, PGDATABASE, ...). On GKE, the Cloud SQL Auth Proxy
// sidecar listens on localhost and logs in with IAM, so no password is set.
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
	pool, err := pgxpool.New(ctx, "")
	if err != nil {
		return err
	}
	defer pool.Close()
	store := NewPostgresStore(pool)

	if len(os.Args) > 1 && os.Args[1] == "migrate" {
		if err := store.Migrate(ctx); err != nil {
			return err
		}
		slog.Info("schema is up to date")
		return nil
	}
	return serve(ctx, NewHandler(store))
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
