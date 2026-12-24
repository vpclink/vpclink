#!/usr/bin/env bash
# VPCLink self-hosted installer (stage-1 open-source release).
#
# Installs the VPCLink control plane (mpf-server) on a fresh Debian 12 /
# Ubuntu 22.04+ amd64 host:
#   - PostgreSQL (default storage driver — same code path as production)
#   - EMQX 5.8 MQTT broker (TLS 8883 for gateway agents, loopback 1883;
#     same broker stack as production, credentials provisioned via the
#     EMQX Management API by mpf-server)
#   - self-signed CA + server certificate (agents trust it via bootstrap;
#     LE certificates can replace it later if you have a domain)
#   - systemd service + daily pg_dump backup (7-day retention)
#
# Usage:
#   sudo bash install.sh                                  # auto-detect public IP
#   sudo MPF_DOMAIN=mqtt.example.com bash install.sh      # with a domain
#   sudo MPF_VERSION=v0.1.0 bash install.sh               # pin a version
#
# After install: edit /etc/mpf/server.yaml (Supabase JWKS URL + admin
# emails), then `systemctl restart mpf-server`. See README.md.

set -euo pipefail

MPF_REPO="${MPF_REPO:-vpclink/vpclink}"
MPF_VERSION="${MPF_VERSION:-latest}"
MPF_DEFAULT_VERSION="v0.1.0"   # used when GitHub API is unreachable (some regions block it)
MPF_DOMAIN="${MPF_DOMAIN:-}"
MPF_ETC_DIR="${MPF_ETC_DIR:-/etc/mpf}"
MPF_CN_BASE="${MPF_CN_BASE:-https://download.vpclink.com/selfhost}"

log()  { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mWARN:\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }

# ---- 0. preflight -----------------------------------------------------------
[ "$(id -u)" -eq 0 ] || die "run as root: sudo bash install.sh"
command -v systemctl >/dev/null || die "systemd required"
command -v apt-get   >/dev/null || die "apt-get required (Debian 12 / Ubuntu 22.04+)"
[ "$(uname -m)" = "x86_64" ] || die "only linux/amd64 is packaged for now"
ARCH="amd64"

# ---- 1. resolve version -----------------------------------------------------
if [ "$MPF_VERSION" = "latest" ]; then
  log "Resolving latest release from GitHub"
  MPF_VERSION=$(curl -fsSL --connect-timeout 8 --max-time 20 \
    "https://api.github.com/repos/${MPF_REPO}/releases/latest" \
    | grep -oP '"tag_name":\s*"\K[^"]+' || true)
  [ -n "$MPF_VERSION" ] || {
    warn "GitHub API unreachable, falling back to ${MPF_DEFAULT_VERSION} (set MPF_VERSION=vX.Y.Z to pin)"
    MPF_VERSION="$MPF_DEFAULT_VERSION"
  }
fi
log "Installing VPCLink ${MPF_VERSION}"

# ---- 2. public address (MQTT broker endpoint + cert SAN) --------------------
BROKER_HOST="$MPF_DOMAIN"
if [ -z "$BROKER_HOST" ]; then
  BROKER_HOST=$(curl -fsSL --max-time 5 https://api.ipify.org 2>/dev/null \
    || curl -fsSL --max-time 5 https://ifconfig.me 2>/dev/null \
    || hostname -I | awk '{print $1}')
fi
[ -n "$BROKER_HOST" ] || die "cannot determine public address; set MPF_DOMAIN=<domain-or-ip>"
if [[ "$BROKER_HOST" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  SAN="IP:${BROKER_HOST}"
else
  SAN="DNS:${BROKER_HOST}"
fi
log "MQTT broker endpoint: ${BROKER_HOST}:8883 (cert SAN: ${SAN})"

# ---- 3. system packages -----------------------------------------------------
log "Installing PostgreSQL (this may take a minute)"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y postgresql openssl curl ca-certificates

# ---- 4. postgres: role + database (idempotent) ------------------------------
log "Preparing PostgreSQL (role mpf, database mpf)"
PGPASS=$(openssl rand -hex 16)
sudo -u postgres psql -tAc "SELECT 1 FROM pg_roles WHERE rolname='mpf'" | grep -q 1 || \
  sudo -u postgres psql -c "CREATE ROLE mpf LOGIN PASSWORD '${PGPASS}'"
sudo -u postgres psql -tAc "SELECT 1 FROM pg_database WHERE datname='mpf'" | grep -q 1 || \
  sudo -u postgres psql -c "CREATE DATABASE mpf OWNER mpf"

# ---- 5. /etc/mpf: master key + dsn ------------------------------------------
mkdir -p "$MPF_ETC_DIR" "$MPF_ETC_DIR/certs" /var/lib/mpf /var/backups/mpf
[ -s "$MPF_ETC_DIR/master.key" ] || {
  openssl rand -base64 32 > "$MPF_ETC_DIR/master.key"
  chmod 600 "$MPF_ETC_DIR/master.key"
}
[ -s "$MPF_ETC_DIR/pg_dsn" ] || {
  printf 'postgres://mpf:%s@127.0.0.1:5432/mpf?sslmode=disable' "$PGPASS" > "$MPF_ETC_DIR/pg_dsn"
  chmod 600 "$MPF_ETC_DIR/pg_dsn"
}

# ---- 6. TLS: self-signed CA + MQTT server certificate (idempotent) ----------
CERT_DIR="$MPF_ETC_DIR/certs"
log "Generating self-signed CA + MQTT server certificate"
if [ ! -s "$CERT_DIR/mqtt-ca.pem" ]; then
  openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
    -subj "/CN=VPCLink Self-hosted MQTT CA" \
    -keyout "$CERT_DIR/ca.key" -out "$CERT_DIR/mqtt-ca.pem" >/dev/null 2>&1
  chmod 600 "$CERT_DIR/ca.key"
fi
if [ ! -s "$CERT_DIR/mqtt-server.crt" ]; then
  openssl req -newkey rsa:2048 -nodes \
    -subj "/CN=${BROKER_HOST}" \
    -keyout "$CERT_DIR/mqtt-server.key" -out "$CERT_DIR/mqtt-server.csr" >/dev/null 2>&1
  openssl x509 -req -in "$CERT_DIR/mqtt-server.csr" \
    -CA "$CERT_DIR/mqtt-ca.pem" -CAkey "$CERT_DIR/ca.key" -CAcreateserial \
    -days 3650 -out "$CERT_DIR/mqtt-server.crt" \
    -extfile <(printf 'subjectAltName=%s' "$SAN") >/dev/null 2>&1
  rm -f "$CERT_DIR/mqtt-server.csr"
  chmod 600 "$CERT_DIR/mqtt-server.key"
fi

# Control-plane MQTT password: stable across re-runs (extracted from the
# existing server.yaml before it gets rewritten in step 9).
MQTT_USER="mpf-server"
MQTT_PASS=$(grep -oP '^  password:\s*"\K[^"]+' "$MPF_ETC_DIR/server.yaml" 2>/dev/null || true)
[ -n "$MQTT_PASS" ] || MQTT_PASS=$(openssl rand -hex 16)

# ---- 7. EMQX 5.8: MQTT broker (same broker stack as production) -------------
# mpf-server provisions per-gateway credentials through the EMQX Management
# API (/api/v5, key files written to /etc/mpf/.emqx-api-key|.emqx-api-secret).
# Retire any leftover mosquitto (old installer versions) — it would hold
# port 1883/8883 and crash-loop EMQX on boot.
if systemctl list-unit-files mosquitto.service >/dev/null 2>&1; then
  systemctl stop mosquitto 2>/dev/null || true
  systemctl disable mosquitto 2>/dev/null || true
fi

log "Installing EMQX 5.8 (MQTT broker, same as production)"
curl -fsSL https://assets.emqx.com/scripts/install-emqx-deb.sh | bash
# Prefer the production minor line (5.8.x) when the repo offers it.
EMQX_VER=$(apt-cache madison emqx 2>/dev/null | awk '$3 ~ /^5\.8\./ {print $3; exit}')
if [ -n "${EMQX_VER:-}" ]; then
  apt-get install -y "emqx=${EMQX_VER}"
else
  warn "EMQX 5.8.x not found in apt repo, installing the latest available version"
  apt-get install -y emqx
fi

log "Configuring EMQX (8883 TLS public / 1883 loopback / dashboard loopback)"
# EMQX runs as its own user and lazily loads certificates: the server key
# must be readable by emqx:emqx, otherwise every TLS handshake is RST'd
# while TCP still accepts (silent agent-side timeout).
mkdir -p /etc/emqx/certs
install -m 0640 -o emqx -g emqx "$CERT_DIR/mqtt-server.crt" /etc/emqx/certs/mqtt-8883.crt
install -m 0640 -o emqx -g emqx "$CERT_DIR/mqtt-server.key" /etc/emqx/certs/mqtt-8883.key
# HOCON baseline (appended, marker-guarded so re-runs stay idempotent):
#   - ssl:8883 public agent channel / tcp:1883 loopback for mpf-server
#   - wss/quic default listeners disabled, dashboard API loopback-only
#   - authenticator + authorization on the built-in database, unmatched
#     topics denied (per-user rules are written by mpf-server via the API)
grep -q 'VPCLink MQTT (install.sh)' /etc/emqx/emqx.conf 2>/dev/null || cat >> /etc/emqx/emqx.conf <<'EOF'

## VPCLink MQTT (install.sh) ------------------------------------------------
listeners.tcp.default {
  bind = "127.0.0.1:1883"
}
listeners.ssl.default {
  bind = "0.0.0.0:8883"
  ssl_options {
    certfile = "/etc/emqx/certs/mqtt-8883.crt"
    keyfile = "/etc/emqx/certs/mqtt-8883.key"
  }
}
listeners.wss.default { enable = false }
listeners.quic.default { enable = false }
dashboard.listeners.http {
  bind = "127.0.0.1:18083"
}
authentication = [
  {
    mechanism = password_based
    backend = built_in_database
    enable = true
  }
]
authorization {
  no_match = deny
  sources = [ { type = built_in_database, enable = true } ]
}
EOF
systemctl enable emqx >/dev/null 2>&1 || true
systemctl restart emqx

log "Waiting for EMQX dashboard (127.0.0.1:18083)"
EMQX_OK=""
for i in $(seq 1 45); do
  # /api/v5/status needs no auth and returns 200 once the node is fully up.
  if curl -fsS -o /dev/null http://127.0.0.1:18083/api/v5/status 2>/dev/null; then
    EMQX_OK=1; break
  fi
  sleep 2
done
[ -n "$EMQX_OK" ] || die "EMQX dashboard did not come up; check 'journalctl -u emqx -n 100'"

log "Creating EMQX Management API key (mpf-prov)"
if [ -s "$MPF_ETC_DIR/.emqx-api-key" ] && [ -s "$MPF_ETC_DIR/.emqx-api-secret" ]; then
  EMQX_API_KEY=$(cat "$MPF_ETC_DIR/.emqx-api-key")
  EMQX_API_SECRET=$(cat "$MPF_ETC_DIR/.emqx-api-secret")
else
  # EMQX 5.8 does not accept default dashboard credentials over the API.
  # Bootstrap: reset the dashboard admin password locally (emqx ctl runs
  # against the local node without auth), log in for a bearer token, then
  # create the API key via the singular /api/v5/api_key endpoint (the
  # plural variant is broken in 5.8.x).
  EMQX_CTL=$(command -v emqx || echo /usr/lib/emqx/bin/emqx)
  DASH_PASS=$(openssl rand -hex 12)
  "$EMQX_CTL" ctl admins passwd admin "$DASH_PASS" >/dev/null \
    || die "cannot reset EMQX dashboard admin password (emqx ctl admins)"
  printf '%s' "$DASH_PASS" > "$MPF_ETC_DIR/.emqx-dashboard"
  chmod 600 "$MPF_ETC_DIR/.emqx-dashboard"
  TOKEN=$(curl -fsS -X POST http://127.0.0.1:18083/api/v5/login \
    -H 'Content-Type: application/json' \
    -d "{\"username\":\"admin\",\"password\":\"${DASH_PASS}\"}" \
    | grep -oP '"token":"\K[^"]+')
  [ -n "$TOKEN" ] || die "EMQX dashboard login failed after password reset"
  EMQX_RESP=$(curl -sS -w '\n%{http_code}' -X POST http://127.0.0.1:18083/api/v5/api_key \
    -H "Authorization: Bearer ${TOKEN}" -H 'Content-Type: application/json' \
    -d '{"name":"mpf-prov","desc":"VPCLink gateway credential provisioning","enable":true}')
  if [ "$(printf '%s' "$EMQX_RESP" | tail -n1)" != "200" ]; then
    # Key exists but its secret is lost (files absent) — delete and recreate.
    curl -fsS -X DELETE http://127.0.0.1:18083/api/v5/api_key/mpf-prov \
      -H "Authorization: Bearer ${TOKEN}" >/dev/null || true
    EMQX_RESP=$(curl -fsS -w '\n%{http_code}' -X POST http://127.0.0.1:18083/api/v5/api_key \
      -H "Authorization: Bearer ${TOKEN}" -H 'Content-Type: application/json' \
      -d '{"name":"mpf-prov","desc":"VPCLink gateway credential provisioning","enable":true}')
  fi
  EMQX_BODY=$(printf '%s' "$EMQX_RESP" | sed '$d')
  EMQX_API_KEY=$(printf '%s' "$EMQX_BODY" | grep -oP '"api_key"\s*:\s*"\K[^"]+' || true)
  EMQX_API_SECRET=$(printf '%s' "$EMQX_BODY" | grep -oP '"(?:api_secret|secret)"\s*:\s*"\K[^"]+' || true)
  [ -n "$EMQX_API_KEY" ] && [ -n "$EMQX_API_SECRET" ] || die "cannot parse EMQX api_key response: ${EMQX_BODY}"
  printf '%s' "$EMQX_API_KEY" > "$MPF_ETC_DIR/.emqx-api-key"
  printf '%s' "$EMQX_API_SECRET" > "$MPF_ETC_DIR/.emqx-api-secret"
  chmod 600 "$MPF_ETC_DIR/.emqx-api-key" "$MPF_ETC_DIR/.emqx-api-secret"
fi

log "Creating EMQX user + authorization rules for the control plane (mpf-server)"
AUTHN="http://127.0.0.1:18083/api/v5/authentication/password_based:built_in_database"
AUTHZ="http://127.0.0.1:18083/api/v5/authorization/sources/built_in_database/rules/users"
MPF_RULES='[{"permission":"allow","action":"all","topic":"mpf/#"},{"permission":"allow","action":"all","topic":"mpfrelay/#"}]'
CODE=$(curl -sS -o /dev/null -w '%{http_code}' -u "$EMQX_API_KEY:$EMQX_API_SECRET" \
  "$AUTHN/users/mpf-server" || true)
if [ "$CODE" = "200" ]; then
  curl -fsS -u "$EMQX_API_KEY:$EMQX_API_SECRET" -X PUT "$AUTHN/users/mpf-server" \
    -H 'Content-Type: application/json' \
    -d "{\"password\":\"${MQTT_PASS}\"}" >/dev/null
else
  curl -fsS -u "$EMQX_API_KEY:$EMQX_API_SECRET" -X POST "$AUTHN/users" \
    -H 'Content-Type: application/json' \
    -d "{\"user_id\":\"${MQTT_USER}\",\"password\":\"${MQTT_PASS}\"}" >/dev/null
fi
CODE=$(curl -sS -o /dev/null -w '%{http_code}' -u "$EMQX_API_KEY:$EMQX_API_SECRET" \
  "$AUTHZ/mpf-server" || true)
if [ "$CODE" = "200" ]; then
  curl -fsS -u "$EMQX_API_KEY:$EMQX_API_SECRET" -X PUT "$AUTHZ/mpf-server" \
    -H 'Content-Type: application/json' \
    -d "{\"username\":\"${MQTT_USER}\",\"rules\":${MPF_RULES}}" >/dev/null
else
  # POST takes an array body in EMQX 5.8 (single-object form is rejected).
  curl -fsS -u "$EMQX_API_KEY:$EMQX_API_SECRET" -X POST "$AUTHZ" \
    -H 'Content-Type: application/json' \
    -d "[{\"username\":\"${MQTT_USER}\",\"rules\":${MPF_RULES}}]" >/dev/null
fi

# ---- 8. download binaries (GitHub primary, mirror fallback) -----------------
log "Downloading mpf-server / mpf-agent ${MPF_VERSION} (${ARCH})"
GH_BASE="https://github.com/${MPF_REPO}/releases/download/${MPF_VERSION}"
CN_BASE="${MPF_CN_BASE}/${MPF_VERSION}"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
fetch() { # fetch <asset> — GitHub first, CN mirror fallback
  curl -fSL --connect-timeout 8 --retry 1 -o "$TMP/$1" "${GH_BASE}/$1" && return 0
  warn "GitHub download failed for $1, trying mirror"
  curl -fSL --connect-timeout 8 --retry 2 -o "$TMP/$1" "${CN_BASE}/$1"
}
fetch "mpf-server-linux-${ARCH}"
fetch "mpf-server-linux-${ARCH}.sha256"
fetch "mpf-agent-linux-${ARCH}"
( cd "$TMP" && sha256sum -c "mpf-server-linux-${ARCH}.sha256" >/dev/null )
install -m 0755 "$TMP/mpf-server-linux-${ARCH}" /usr/local/bin/mpf-server
install -m 0755 "$TMP/mpf-agent-linux-${ARCH}"  /usr/local/bin/mpf-agent

# ---- 9. server.yaml ---------------------------------------------------------
log "Writing ${MPF_ETC_DIR}/server.yaml"
if [ -f "$MPF_ETC_DIR/server.yaml" ]; then
  cp -a "$MPF_ETC_DIR/server.yaml" "$MPF_ETC_DIR/server.yaml.bak-$(date +%Y%m%d%H%M%S)"
fi
# Re-runs must keep the existing credential seed (agents derive passwords
# from it; rotating it would strand already-installed gateways).
SEED=$(grep -oP '^\s*mqtt_credential_seed:\s*"\K[0-9a-f]{32,}' "$MPF_ETC_DIR/server.yaml" 2>/dev/null || true)
[ -n "$SEED" ] || SEED=$(openssl rand -hex 32)
cat > "$MPF_ETC_DIR/server.yaml" <<EOF
# VPCLink control plane configuration (generated by install.sh).
# Full option reference: configs/server.example.yaml in the source repository.

listen: ":8080"

store:
  driver: pg
  dsn_file: "${MPF_ETC_DIR}/pg_dsn"
  master_key_file: "${MPF_ETC_DIR}/master.key"

mqtt:
  broker: "tcp://127.0.0.1:1883"
  client_id: "mpf-server"
  username: "${MQTT_USER}"
  password: "${MQTT_PASS}"
  topic_prefix: "mpf"
  qos: 1
  keepalive_sec: 30
  timeout_sec: 60

auth:
  system_token: ""
  # REQUIRED: Supabase project JWKS endpoint (free tier is enough).
  # https://<project-ref>.supabase.co/auth/v1/.well-known/jwks.json
  supabase_jwks_url: ""
  # Console admin emails (Supabase JWT email claim). Enables /api/v1/admin/*.
  admin_emails: []

# Cloud providers. Tenant-credential clouds (azure / gcp / ovh / yandex)
# work out of the box — tenants enter their own credentials in the console.
# Platform-credential clouds (aliyun / tencent / huawei / aws / volcengine)
# need a platform-side sub-account configured here, see README.md.
providers:
  mock: {}
  # aliyun:
  #   access_key_id: "LTAI..."
  #   access_key_secret: "..."
  #   region: "cn-hangzhou"

agent:
  broker_public: "ssl://${BROKER_HOST}:8883"
  tls_server_name: "${BROKER_HOST}"
  mqtt_ca_file: "${CERT_DIR}/mqtt-ca.pem"
  mqtt_credential_seed: "${SEED}"
  agent_bin_file: "/usr/local/bin/mpf-agent"

underlay:
  speeder_enabled: false
EOF
chmod 600 "$MPF_ETC_DIR/server.yaml"

# ---- 10. systemd ------------------------------------------------------------
log "Installing systemd service"
cat > /etc/systemd/system/mpf-server.service <<'EOF'
[Unit]
Description=VPCLink control plane (mpf-server)
After=network-online.target emqx.service postgresql.service
Wants=network-online.target

[Service]
Type=simple
User=root
ExecStart=/usr/local/bin/mpf-server --config /etc/mpf/server.yaml
Restart=on-failure
RestartSec=5
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now mpf-server

# ---- 11. daily backup cron (7-day retention) --------------------------------
cat > /etc/cron.d/mpf-backup <<'EOF'
# VPCLink daily database backup (generated by install.sh)
17 3 * * * root sudo -u postgres pg_dump mpf | gzip > /var/backups/mpf/mpf-$(date +\%Y\%m\%d).sql.gz && find /var/backups/mpf -name 'mpf-*.sql.gz' -mtime +7 -delete
EOF
chmod 0644 /etc/cron.d/mpf-backup

# ---- 12. summary ------------------------------------------------------------
sleep 2
ACTIVE=$(systemctl is-active mpf-server || true)
cat <<EOF

============================================================
 VPCLink ${MPF_VERSION} installed
============================================================
 Service : systemctl status mpf-server     [${ACTIVE}]
 Console : http://${BROKER_HOST}:8080
 MQTT    : ssl://${BROKER_HOST}:8883 (EMQX, TLS, self-signed CA)

 NEXT STEPS (required):
 1) Create a free Supabase project: https://supabase.com
 2) Edit /etc/mpf/server.yaml:
      auth.supabase_jwks_url: "https://<project-ref>.supabase.co/auth/v1/.well-known/jwks.json"
      auth.admin_emails: ["you@example.com"]
 3) systemctl restart mpf-server
 4) Open http://${BROKER_HOST}:8080, sign up, add cloud accounts,
    create your first cross-cloud link.

 SECURITY NOTES:
 - The console is plain HTTP on :8080. Put it behind an HTTPS
   reverse proxy (nginx/caddy) before exposing to the internet,
   or restrict :8080 to trusted networks.
 - Gateway agents need TCP 8883 reachable (e.g. ufw allow 8883/tcp).
 - The EMQX dashboard API is loopback-only (127.0.0.1:18083);
   its admin password is in ${MPF_ETC_DIR}/.emqx-dashboard (root-only).
 - Database backups: /var/backups/mpf (daily, 7-day retention).
============================================================
EOF
