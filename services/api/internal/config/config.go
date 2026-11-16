package config

import (
	"fmt"
	"net"
	"os"
	"strconv"
	"time"
)

// Config holds validated process configuration.
type Config struct {
	HTTPAddr        string
	ShutdownTimeout time.Duration
}

// Load reads environment variables, using defaults only for unset values.
func Load() (Config, error) {
	cfg := Config{HTTPAddr: env("HTTP_ADDR", ":8080")}
	_, port, err := net.SplitHostPort(cfg.HTTPAddr)
	if err != nil {
		return Config{}, fmt.Errorf("HTTP_ADDR must be host:port: %w", err)
	}
	portNumber, err := strconv.Atoi(port)
	if err != nil || portNumber < 1 || portNumber > 65535 {
		return Config{}, fmt.Errorf("HTTP_ADDR port must be between 1 and 65535")
	}
	cfg.ShutdownTimeout, err = time.ParseDuration(env("SHUTDOWN_TIMEOUT", "10s"))
	if err != nil || cfg.ShutdownTimeout <= 0 {
		return Config{}, fmt.Errorf("SHUTDOWN_TIMEOUT must be a positive duration")
	}
	return cfg, nil
}

func env(key, fallback string) string {
	if value, ok := os.LookupEnv(key); ok {
		return value
	}
	return fallback
}
