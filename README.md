# VPCLink — Multi-Cloud Private Network Interconnect

Connect VPCs across cloud providers over encrypted WireGuard tunnels — minute-level provisioning, no data-plane traffic ever leaves your own cloud accounts.

[Website](https://vpclink.com) · [Documentation](docs/help/zh/quickstart.md) · [Releases](https://github.com/vpclink/vpclink/releases) · [Community](https://github.com/vpclink/vpclink/discussions)

## Highlights

**Core capabilities** (the same feature set that powers [vpclink.com](https://vpclink.com)):

| Capability | What you get |
|---|---|
| **L3 private link** | Layer-3 routing between VPCs — cross-cloud subnets talk like one private network |
| **L2 link** | Layer-2 network extension with unchanged IPs for migration and disaster recovery |
| **High availability** | Hot-standby backup gateway takes over automatically — zero route changes on the peer side |
| **Real-time link monitoring** | Continuous tunnel quality probing with instant visibility of loss and failures |

**Three signature capabilities** — more than connectivity, steadier / faster / more direct:

1. **Dual-gateway high availability** — hot-standby gateway pair with automatic failover in seconds; your traffic never notices.
2. **Network acceleration** — in-house smart acceleration algorithms repair packet loss on the fly for smooth cross-cloud transfer.
3. **Dedicated-line acceleration** — an end-to-end dedicated acceleration channel straight to the peer, bypassing public-network congestion and detours.

## How it works

```
┌────────────────────────────────────────────────────────────────────────┐
│ Control plane (self-hosted, single host)                               │
│   mpf-server + PostgreSQL + EMQX 5.8                                   │
│   Console SPA embedded in one Go binary; Caddy auth gateway (Supabase) │
└───────────────────────────────┬────────────────────────────────────────┘
                                │ MQTT over TLS (management channel only)
        ┌───────────────────────┴───────────────────────┐
        ▼                                               ▼
┌─────────── Cloud A ───────────┐         ┌─────────── Cloud B ───────────┐
│ VPC (business subnets)        │         │ VPC (business subnets)        │
│  ┌─────────┐  ┌──────────┐    │         │    ┌─────────┐                │
│  │Primary GW│  │Standby GW│   │◄──WG───►│    │ Gateway │                │
│  └────┬────┘  └──────────┘    │ public  │    └────┬────┘                │
│       └──── BGP routes ───────┼─tunnel──┼─────────┘                     │
└───────────────────────────────┘         └───────────────────────────────┘
```

- **The control plane only pushes configuration**: gateways in your VPCs talk to each other directly over WireGuard — the data plane never touches the control plane.
- **All credentials are yours**: every cloud is driven by your own credentials (AK/SK); gateways are created inside *your* cloud accounts and can be released anytime.

## Four steps to connect

1. **Create account** — sign up with email on your self-hosted console.
2. **Add cloud account** — authorize with a cloud sub-account AK/SK.
3. **Pick both ends** — choose clouds, regions and subnets to connect.
4. **One-click connection** — the platform deploys gateways and routes automatically.

## Typical scenarios

| Scenario | What it means |
|---|---|
| **Cross-cloud DR & backup** | Replicate critical systems across clouds and switch over in minutes |
| **Hybrid / multi-region networking** | One private network across regions and clouds |
| **Multi-cloud interconnection** | Direct low-latency access for databases and middleware across clouds |

## Security & compliance

- **Encrypted transport** — all cross-cloud traffic travels through encrypted tunnels, unreadable on the public internet.
- **Least privilege** — use a dedicated cloud sub-account AK/SK with only gateway-deployment permissions; revoke access anytime.
- **Resource ownership** — gateways and link resources are created inside your own cloud account.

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
5. With `MPF_SUPABASE_URL` / `MPF_SUPABASE_ANON_KEY` set: installs **Caddy** as the auth gateway — same-origin `/auth/*` is reverse-proxied to *your* Supabase project (same shape as production's web layer)
6. Downloads **mpf-server / mpf-agent** binaries (GitHub Releases primary, mirror fallback, sha256 verified) to `/usr/local/bin/`
7. Renders `/etc/mpf/server.yaml`, installs and starts the **systemd** service
8. Sets up a **daily `pg_dump` backup** (7-day retention) in `/etc/cron.d/mpf-backup`

### Post-install: Supabase (required for signup, ~5 minutes)

Tenant authentication uses [Supabase](https://supabase.com) (free tier is enough).
Create a free project, then run the installer with its URL + publishable key:

```bash
sudo MPF_SUPABASE_URL=https://<project-ref>.supabase.co \
     MPF_SUPABASE_ANON_KEY=<anon-key> \
     MPF_ADMIN_EMAILS=you@example.com \
     bash install.sh
```

This wires up everything end to end: the JWKS verification endpoint lands in
`/etc/mpf/server.yaml`, and Caddy proxies the console's same-origin `/auth/*`
requests to your project (the released SPA always talks to its own origin —
its bundled public anon key is rewritten to yours by the gateway, real session
JWTs pass through untouched). Re-running the installer with new values is safe
and idempotent.

Then open `http://<host>/` (Caddy on `:80`), sign up, add cloud accounts, create
your first link.

**Security note**: the console is plain HTTP behind Caddy (mpf-server itself
listens on loopback `:8080` when the auth gateway is installed). For HTTPS,
point a domain at the host and replace `:80` in `/etc/caddy/Caddyfile` with the
domain — Caddy then fetches certificates automatically. Gateway agents need
TCP `8883` reachable from the internet.

## Supported clouds

**All nine providers run on your own credentials** — there is no platform-managed
account anywhere. Azure / GCP / OVH / Yandex are entered per-tenant in the console;
Aliyun / Tencent Cloud / Huawei Cloud / AWS / Volcengine are configured once in
`server.yaml` (`providers:` section, documented inline in `configs/server.example.yaml`).

| Where you enter credentials | Providers |
|---|---|
| Console, per tenant (each user brings their own AK/SK) | Azure, GCP, OVH Cloud, Yandex Cloud |
| `server.yaml` `providers:` (operator-level, still your own account) | Aliyun, Tencent Cloud, Huawei Cloud, AWS, Volcengine |

## Upgrading

```bash
sudo MPF_VERSION=vX.Y.Z bash install.sh
```

Re-runs are safe: existing config, TLS certificates and the MQTT credential seed are preserved (config backed up, binaries replaced, service restarted).

## Documentation

Full user documentation lives in this repository (the same docs as the
[help center](https://vpclink.com/help/quickstart) on vpclink.com):

**Getting started**

- [Quick start: your first link](docs/help/en/quickstart.md)
- [Cloud account credentials](docs/help/en/credentials.md)

**Interconnect scenarios**

- [Alibaba Cloud ↔ Tencent Cloud](docs/help/en/aliyun-tencent.md) · [↔ Huawei Cloud](docs/help/en/aliyun-huawei.md) · [↔ AWS](docs/help/en/aliyun-aws.md) · [↔ Azure](docs/help/en/aliyun-azure.md) · [↔ Google Cloud](docs/help/en/aliyun-gcp.md)
- [Tencent Cloud ↔ Huawei Cloud](docs/help/en/tencent-huawei.md) · [OVH Cloud ↔ Google Cloud](docs/help/en/ovh-gcp.md) · [Yandex Cloud ↔ Google Cloud](docs/help/en/yandex-gcp.md)

**Advanced**

- [Cross-VPC within one cloud](docs/help/en/samecloud-vpc.md)
- [Dual-gateway HA networking](docs/help/en/ha-network.md)

**Reference**

- [FAQ](docs/help/en/faq.md)

All documents are bilingual — Chinese versions live under [docs/help/zh/](docs/help/zh/quickstart.md).

Questions and feedback: [GitHub Discussions](https://github.com/vpclink/vpclink/discussions) · contact: vpclink@outlook.com

## License

Licensed under [Elastic License 2.0](LICENSE) — free to self-host, modify and redistribute; you may **not** offer it as a managed service or remove license/copyright notices. Commercial licensing available on request.
