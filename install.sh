#!/usr/bin/env bash
# VPCLink self-hosted installer (stage-1 open-source release).
#
# Installs the VPCLink control plane (mpf-server) on a fresh Debian 12 /
# Ubuntu 22.04+ amd64 host:
#   - PostgreSQL (default storage driver — same code path as production)
#   - mosquitto MQTT broker (TLS 8883 for gateway agents, loopback 1883)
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
log "Installing postgresql + mosquitto (this may take a minute)"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y postgresql mosquitto openssl curl ca-certificates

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

# ---- 7. mosquitto: TLS listener + ACL + password file -----------------------
log "Configuring mosquitto (8883 TLS public / 1883 loopback)"
mkdir -p /etc/mosquitto/conf.d
grep -q '^include_dir' /etc/mosquitto/mosquitto.conf 2>/dev/null || \
  echo 'include_dir /etc/mosquitto/conf.d' >> /etc/mosquitto/mosquitto.conf
cat > /etc/mosquitto/conf.d/mpf.conf <<EOF
# VPCLink MQTT broker (generated by install.sh)
# Auth/ACL settings apply per listener.
per_listener_settings true

# Gateway management channel (public): TLS 1.2+ + per-gateway credentials.
# The password file is populated dynamically by mpf-server (username=agentID).
listener 8883 0.0.0.0
protocol mqtt
allow_anonymous false
password_file /etc/mosquitto/passwd
acl_file /etc/mosquitto/acl
certfile ${CERT_DIR}/mqtt-server.crt
keyfile ${CERT_DIR}/mqtt-server.key
tls_version tlsv1.2

# Control plane loopback listener (mpf-server connects from localhost).
listener 1883 127.0.0.1
protocol mqtt
allow_anonymous true
EOF
cat > /etc/mosquitto/acl <<'EOF'
# VPCLink MQTT ACL (generated by install.sh)
# Gateway users (username=agentID) may only access their own topics:
#   mpf/<siteID>/<agentID>/{cmd,status,ack}
pattern readwrite mpf/+/%u/#
EOF
touch /etc/mosquitto/passwd
chown mosquitto:mosquitto /etc/mosquitto/passwd /etc/mosquitto/acl
chmod 0640 /etc/mosquitto/passwd /etc/mosquitto/acl
systemctl restart mosquitto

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
  mqtt_users_file: "/etc/mosquitto/passwd"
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
After=network-online.target mosquitto.service postgresql.service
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
 MQTT    : ssl://${BROKER_HOST}:8883 (TLS, self-signed CA)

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
 - Database backups: /var/backups/mpf (daily, 7-day retention).
============================================================
EOF
