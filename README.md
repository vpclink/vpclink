# VPCLink — Multi-Cloud Private Network Interconnect

VPCLink connects VPCs across cloud providers over encrypted WireGuard tunnels — one授权, minute-level provisioning, no data-plane traffic ever leaves your own cloud accounts.

> 自托管控制面 + 数据面：平台在你的云账号内自动创建网关、建立加密隧道、写入路由，跨云私网分钟级打通。

## Highlights

| Capability | What you get |
|---|---|
| **Cross-cloud private links** | Aliyun / Tencent Cloud / Huawei Cloud / AWS / Azure / GCP / OVH / Yandex / Volcengine — 9 providers, more on the way |
| **Dual-gateway high availability** | Hot-standby gateway pair with automatic failover in seconds |
| **Network acceleration** | In-house loss-repair algorithms smooth cross-cloud transfer |
| **Dedicated acceleration channel** | End-to-end direct channel bypassing public-network detours |
| **IP-unchanged migration** | Selective /32 ARP proxy — VMs keep their IPs when moving across clouds |

## How it works

```
┌─────────── Cloud A ───────────┐         ┌─────────── Cloud B ───────────┐
│ VPC (business subnets)        │         │ VPC (business subnets)        │
│  ┌─────────┐  ┌─────────┐     │         │     ┌─────────┐               │
│  │Primary GW│  │Standby GW│    │◄──WG───►│     │  Gateway │               │
│  └────┬────┘  └──────────┘     │ public  │     └────┬────┘               │
│       └──── BGP routes ────────┼─tunnel──┼──────────┘                    │
└───────────────────────────────┘         └───────────────────────────────┘
        ▲
        │ MQTT over TLS (management channel only)
┌───────┴────────────────────────────────────────────────────────────────┐
│ mpf-server (control plane) + PostgreSQL + EMQX 5.8                     │
│ Console SPA embedded in a single Go binary                             │
└────────────────────────────────────────────────────────────────────────┘
```

- **Data plane never touches the control plane**: gateways in your VPCs talk to each other directly over WireGuard; the control plane only pushes configuration via MQTT.
- **Credentials stay yours**: tenants enter their own cloud credentials (AK/SK); gateways are created inside *your* cloud accounts.

## Quick start (self-host)

**Prerequisites**: a fresh Debian 12 / Ubuntu 22.04+ host, linux/amd64, root access. A domain is optional (a self-signed CA is generated automatically; agents trust it via bootstrap).

```bash
sudo bash install.sh
# or with a domain:
sudo MPF_DOMAIN=mqtt.example.com bash install.sh
```

The installer does all of this for you:

1. Installs **PostgreSQL** via apt and **EMQX 5.8** (the same MQTT broker stack as production)
2. Creates the `mpf` database and role, writes the DSN + master key to `/etc/mpf/`
3. Generates a **self-signed CA + MQTT server certificate** (`/etc/mpf/certs/`)
4. Configures **EMQX**: TLS `8883` for gateway agents, loopback `1883` for the control plane, dashboard API loopback-only; per-gateway credentials are provisioned by mpf-server via the EMQX Management API
5. Downloads **mpf-server / mpf-agent** binaries (GitHub Releases primary, mirror fallback, sha256 verified) to `/usr/local/bin/`
6. Renders `/etc/mpf/server.yaml`, installs and starts the **systemd** service
7. Sets up a **daily `pg_dump` backup** (7-day retention) in `/etc/cron.d/mpf-backup`

### Post-install (required, ~5 minutes)

1. Create a free project at [supabase.com](https://supabase.com) (used for tenant authentication)
2. Edit `/etc/mpf/server.yaml`:
   ```yaml
   auth:
     supabase_jwks_url: "https://<project-ref>.supabase.co/auth/v1/.well-known/jwks.json"
     admin_emails: ["you@example.com"]
   ```
3. `systemctl restart mpf-server`
4. Open `http://<host>:8080`, sign up, add cloud accounts, create your first link

**Security note**: the console is plain HTTP on `:8080`. Put it behind an HTTPS reverse proxy (nginx/caddy) before exposing it, or restrict `:8080` to trusted networks. Gateway agents need TCP `8883` reachable from the internet.

## Supported clouds

| Type | Providers | Setup |
|---|---|---|
| Tenant-credential | Azure, GCP, OVH, Yandex | Works out of the box — tenants enter their own credentials in the console |
| Platform-credential | Aliyun, Tencent Cloud, Huawei Cloud, AWS, Volcengine | Needs a platform-side sub-account in `server.yaml` (`providers:` section), documented inline in `configs/server.example.yaml` |

## Upgrading

```bash
sudo MPF_VERSION=vX.Y.Z bash install.sh
```

Re-runs are safe: existing config, TLS certificates and the MQTT credential seed are preserved (config backed up, binaries replaced, service restarted).

## Documentation

- [Product design](docs/多云私网互联平台产品设计.md) — architecture, deployment modes, scenarios, roadmap

## License

Licensed under [Elastic License 2.0](../LICENSE) — free to self-host, modify and redistribute; you may **not** offer it as a managed service or remove license/copyright notices. Commercial licensing available on request.
