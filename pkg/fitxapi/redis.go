package fitxapi

import (
	"bufio"
	"fmt"
	"net"
	"strconv"
	"strings"
	"sync"
	"time"
)

// Cache abstracts Redis (TTL keys for OTP, dynamic 60s QR anti-replay tokens, and club crowd cache)
// with an automatic in-memory fallback when Redis is unreachable in local dev/unit tests.
type Cache interface {
	SetEX(key, val string, ttl time.Duration) error
	Get(key string) (string, bool)
	Del(key string) error
	BackendName() string
}

// MemoryCache provides thread-safe TTL storage for tests and zero-setup local runs.
type MemoryCache struct {
	mu    sync.Mutex
	items map[string]cacheEntry
}

type cacheEntry struct {
	val string
	exp time.Time
}

func NewMemoryCache() *MemoryCache {
	return &MemoryCache{items: make(map[string]cacheEntry)}
}

func (m *MemoryCache) SetEX(key, val string, ttl time.Duration) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.items[key] = cacheEntry{val: val, exp: time.Now().Add(ttl)}
	return nil
}

func (m *MemoryCache) Get(key string) (string, bool) {
	m.mu.Lock()
	defer m.mu.Unlock()
	item, ok := m.items[key]
	if !ok || time.Now().After(item.exp) {
		delete(m.items, key)
		return "", false
	}
	return item.val, true
}

func (m *MemoryCache) Del(key string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.items, key)
	return nil
}

func (m *MemoryCache) BackendName() string { return "in-memory-ttl" }

// RedisRESPClient is a zero-dependency stdlib RESP2 TCP client for Redis 7+.
type RedisRESPClient struct {
	addr string
}

func NewCache(redisAddr string) Cache {
	if redisAddr == "" {
		return NewMemoryCache()
	}
	c := &RedisRESPClient{addr: redisAddr}
	if err := c.ping(); err != nil {
		return NewMemoryCache()
	}
	return c
}

func (r *RedisRESPClient) ping() error {
	resp, err := r.exec("PING")
	if err != nil || !strings.Contains(resp, "PONG") {
		return fmt.Errorf("redis ping failed: %v", err)
	}
	return nil
}

func (r *RedisRESPClient) SetEX(key, val string, ttl time.Duration) error {
	secs := strconv.Itoa(int(ttl.Seconds()))
	_, err := r.exec("SETEX", key, secs, val)
	return err
}

func (r *RedisRESPClient) Get(key string) (string, bool) {
	val, err := r.exec("GET", key)
	if err != nil || val == "" {
		return "", false
	}
	return val, true
}

func (r *RedisRESPClient) Del(key string) error {
	_, err := r.exec("DEL", key)
	return err
}

func (r *RedisRESPClient) BackendName() string { return "redis://" + r.addr }

func (r *RedisRESPClient) exec(args ...string) (string, error) {
	conn, err := net.DialTimeout("tcp", r.addr, 1500*time.Millisecond)
	if err != nil {
		return "", err
	}
	defer conn.Close()
	_ = conn.SetDeadline(time.Now().Add(2 * time.Second))

	var sb strings.Builder
	sb.WriteString(fmt.Sprintf("*%d\r\n", len(args)))
	for _, a := range args {
		sb.WriteString(fmt.Sprintf("$%d\r\n%s\r\n", len(a), a))
	}
	if _, err := conn.Write([]byte(sb.String())); err != nil {
		return "", err
	}

	reader := bufio.NewReader(conn)
	line, err := reader.ReadString('\n')
	if err != nil {
		return "", err
	}
	line = strings.TrimRight(line, "\r\n")
	switch {
	case strings.HasPrefix(line, "+"):
		return line[1:], nil
	case strings.HasPrefix(line, ":"):
		return line[1:], nil
	case strings.HasPrefix(line, "-"):
		return "", fmt.Errorf("redis error: %s", line[1:])
	case strings.HasPrefix(line, "$"):
		n, _ := strconv.Atoi(line[1:])
		if n < 0 {
			return "", nil
		}
		buf := make([]byte, n+2)
		if _, err := reader.Read(buf); err != nil {
			return "", err
		}
		return string(buf[:n]), nil
	default:
		return line, nil
	}
}
