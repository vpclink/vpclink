# VPCLink — Multi-Cloud Private Interconnect (Self-Hosted)

Connect cross-cloud private networks in one click. Establish encrypted private network links across Alibaba Cloud, Tencent Cloud, Huawei Cloud, Volcengine, AWS, Azure, GCP, OVH Cloud and Yandex Cloud: the platform deploys gateways and encrypted tunnels automatically — no public exposure of your business VPCs.

[Website](https://vpclink.com) · [Documentation](docs/help/en/quickstart.md) · [Releases](https://github.com/vpclink/vpclink/releases) · [Community](https://github.com/vpclink/vpclink/discussions)

## Core Capabilities

| Capability | Description |
|---|---|
| **L3 Private Link** | Layer-3 routing between VPCs — cross-cloud subnets talk like one private network. |
| **L2 Link** | Layer-2 network extension with unchanged IPs for migration and disaster recovery. |
| **High Availability** | Hot-standby backup gateway takes over automatically — zero route changes on the peer side. |
| **Real-Time Link Monitoring** | Continuous tunnel quality probing with instant visibility of loss and failures. |

**Three Core Capabilities** — more than connectivity: steadier, faster, more direct.

1. **Dual-Gateway High Availability** — hot-standby gateway pair with automatic failover in seconds — your traffic never notices.
2. **Network Acceleration** — in-house smart acceleration algorithms repair packet loss on the fly for smooth cross-cloud transfer.
3. **Dedicated-Line Acceleration** — an end-to-end dedicated acceleration channel straight to the peer — bypassing public-network congestion and detours.

## How It Works

Gateways run inside your own VPCs; the two gateways build an encrypted tunnel over the public internet, and interconnect routes are pushed automatically by the platform.

```
┌────────────────────────────────────────────────────────────────────────┐
│ Control plane (self-hosted, single host)                               │
│   mpf-server + PostgreSQL + EMQX 5.8 (sign-up/login via Caddy+Supabase)│
│   Console SPA embedded in one Go binary                                │
└───────────────────────────────┬────────────────────────────────────────┘
                                │ MQTT over TLS (management channel only)
        ┌───────────────────────┴───────────────────────┐
        ▼                                               ▼
┌─────────── Cloud A ───────────┐         ┌─────────── Cloud B ───────────┐
│ VPC (your business subnets)   │         │ VPC (your business subnets)   │
│  ┌─────────┐  ┌──────────┐    │         │    ┌─────────┐                │
│  │Primary GW│  │Standby GW│   │◄encrypted tunnel►│ Gateway │           │
│  └────┬────┘  └──────────┘    │         │    └────┬────┘                │
│       └─ routes pushed ───────┼─────────┼─────────┘                     │
└───────────────────────────────┘         └───────────────────────────────┘
```

- Gateways are deployed inside your own VPCs.
- The two gateways build an encrypted tunnel over the internet.
- Interconnect routes are pushed automatically — subnets reach each other.
- The control plane only pushes configuration: data-plane traffic never touches it.
- All cloud resources run inside your own cloud account; related fees are paid by you directly to the cloud provider.

## Four Steps to Connect

1. **Create Account** — sign up with email to start a trial.
2. **Add Cloud Account** — authorize with a cloud sub-account AK/SK.
3. **Pick Both Ends** — choose clouds, regions and subnets to connect.
4. **One-Click Connection** — the platform deploys gateways and routes automatically.

## Typical Scenarios

| Scenario | Description |
|---|---|
| **Cross-Cloud DR & Backup** | Replicate critical systems across clouds and switch over in minutes. |
| **Hybrid / Multi-Region Networking** | One private network across regions and clouds. |
| **Multi-Cloud Interconnection** | Direct low-latency access for databases and middleware across clouds. |

## Security & Compliance

Three layers: encrypted transport, least privilege, and resource ownership.

- **Encrypted Transport** — all cross-cloud traffic travels through encrypted tunnels, unreadable on the public internet.
- **Least Privilege** — use a dedicated cloud sub-account AK/SK with only gateway-deployment permissions; revoke access anytime.
- **Resource Ownership** — gateways and link resources are created inside your own cloud account — release them anytime.

## Supported Clouds

Alibaba Cloud, Tencent Cloud, Huawei Cloud, Volcengine, AWS, Azure, GCP, OVH Cloud, Yandex Cloud — all nine providers work **out of the box** on tenant-owned credentials: users enter their own AK/SK (or one-click authorization) in the console under "Cloud Accounts", and gateways are created inside the user's own cloud account.

**Deployers never configure cloud account credentials in `server.yaml`** — cloud credentials are entered only by tenants in the console, and the installer enables all nine providers. See [Cloud account credentials](docs/help/en/credentials.md) for per-provider authorization prep.

## Self-Host Deployment

This repository ships a ready-to-run self-hosted release: one Go binary (console embedded) + install script + help docs, no source needed.

**Prerequisites**: a fresh Debian 12 / Ubuntu 22.04+ host, linux/amd64, root access. A domain is optional — without one, a self-signed CA is generated automatically and gateway agents trust it via bootstrap.

```bash
sudo bash install.sh
# with a domain:
sudo MPF_DOMAIN=mqtt.example.com bash install.sh
```

The installer does all of this for you:

1. Installs **PostgreSQL** via apt and **EMQX 5.8** (the same MQTT broker stack as production)
2. Creates the `mpf` database and role, writes the DSN + master key to `/etc/mpf/`
3. Generates a **self-signed CA + MQTT server certificate** (`/etc/mpf/certs/`)
4. Configures **EMQX**: TLS `8883` for gateway agents, loopback `1883` for the control plane; per-gateway credentials are provisioned by mpf-server
5. Downloads **mpf-server / mpf-agent** binaries (GitHub Releases primary, mirror fallback, sha256 verified)
6. Renders `/etc/mpf/server.yaml`, installs and starts the **systemd** service
7. Sets up a **daily `pg_dump` backup** (7-day retention)

### Post-install: sign-up/login management (Supabase, ~5 minutes)

Tenant sign-up and login are powered by [Supabase](https://supabase.com) (free tier is enough). Create a free project, then re-run the installer with its URL + publishable key:

```bash
sudo MPF_SUPABASE_URL=https://<project-ref>.supabase.co \
     MPF_SUPABASE_ANON_KEY=<anon-key> \
     MPF_ADMIN_EMAILS=you@example.com \
     bash install.sh
```

This installs **Caddy** and wires everything end to end: the console's same-origin `/auth/*` sign-up/login requests are forwarded to your own Supabase project, and the JWKS verification endpoint lands in `/etc/mpf/server.yaml`. Re-running the installer with new values is safe and idempotent.

Then open `http://<host>/` (Caddy on `:80`), sign up, add cloud accounts, and create your first cross-cloud link.

**Security note**: the console is plain HTTP behind Caddy. For HTTPS, point a domain at the host and replace `:80` in `/etc/caddy/Caddyfile` with the domain — Caddy then fetches certificates automatically. Gateway agents need TCP `8883` reachable from the internet.

### Upgrading

```bash
sudo MPF_VERSION=vX.Y.Z bash install.sh
```

Re-runs are safe: existing config, TLS certificates and the MQTT credential seed are preserved (config backed up, binaries replaced, service restarted).

## Documentation

Full user documentation ships with this repository (the same docs as the [help center](https://vpclink.com/help/quickstart) on vpclink.com):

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

## License

Licensed under [Elastic License 2.0](LICENSE) — free to self-host, modify and redistribute; you may **not** offer it as a managed service or remove license/copyright notices. Commercial licensing available on request.

---

VPClink uses the cloud credentials you authorize to create and manage gateway resources inside your own cloud account. Cross-cloud traffic is transported end-to-end over encrypted tunnels; the platform never touches your business data.

Questions and feedback: [GitHub Discussions](https://github.com/vpclink/vpclink/discussions) · Contact: vpclink@outlook.com
