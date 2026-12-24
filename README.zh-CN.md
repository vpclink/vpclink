# VPCLink — 跨云私网互联平台（自托管）

VPCLink 通过加密 WireGuard 隧道打通跨云厂商的 VPC 私网——一次授权，分钟级开通，数据面流量全程不离开你自己的云账号。

## 核心能力

| 能力 | 说明 |
|---|---|
| **跨云私网链路** | 阿里云 / 腾讯云 / 华为云 / AWS / Azure / GCP / OVH / Yandex / 火山引擎，9 家云商持续扩展 |
| **双机高可靠** | 网关双机热备，故障秒级自动接管，业务无感 |
| **网络加速** | 自研丢包修复算法，跨云传输平稳提速 |
| **专线加速** | 端到端专用加速通道，绕开公网拥堵与绕行 |
| **IP 不变迁移** | /32 选择性 ARP 代答——虚拟机跨云迁移后 IP 完全不变 |

## 工作原理

```
┌─────────── 云 A ──────────────┐         ┌─────────── 云 B ──────────────┐
│ VPC（业务子网）               │         │ VPC（业务子网）               │
│  ┌────────┐  ┌────────┐       │         │     ┌────────┐                │
│  │ 主网关 │  │ 备网关 │       │◄─WG───►│     │  网关  │                │
│  └───┬────┘  └────────┘       │  公网   │     └───┬────┘                │
│      └──── BGP 路由 ───────────┼─隧道───┼─────────┘                     │
└───────────────────────────────┘         └───────────────────────────────┘
        ▲
        │ MQTT over TLS（仅管理通道）
┌───────┴────────────────────────────────────────────────────────────────┐
│ mpf-server（控制面）+ PostgreSQL + EMQX 5.8                            │
│ 控制台 SPA 内嵌于单个 Go 二进制                                        │
└────────────────────────────────────────────────────────────────────────┘
```

- **数据面与控制面完全解耦**：你 VPC 内的网关之间直接走 WireGuard 加密隧道；控制面只经 MQTT 下发配置。
- **凭据自主可控**：租户在控制台录入自己的云凭据（AK/SK），网关创建在**你自己的**云账号内。

## 快速自托管

**前置条件**：一台全新的 Debian 12 / Ubuntu 22.04+ 主机（linux/amd64），root 权限。域名可选（无域名自动生成自签 CA，agent 装机时自动信任）。

```bash
sudo bash install.sh
# 有域名时：
sudo MPF_DOMAIN=mqtt.example.com bash install.sh
```

安装脚本自动完成：

1. apt 安装 **PostgreSQL**，并安装 **EMQX 5.8**（与生产同款 MQTT broker）
2. 创建 `mpf` 数据库与角色，DSN + 主密钥写入 `/etc/mpf/`
3. 生成**自签 CA + MQTT 服务端证书**（`/etc/mpf/certs/`）
4. 配置 **EMQX**：公网 `8883` TLS（agent 管理通道）+ 回环 `1883`（控制面），Dashboard API 仅回环可达；每网关凭据由 mpf-server 经 EMQX Management API 动态预配
5. 指定 `MPF_SUPABASE_URL` / `MPF_SUPABASE_ANON_KEY` 时：安装 **Caddy** 认证网关——同源 `/auth/*` 反代到**你自己的** Supabase 项目（与生产 web 层同形态）
6. 下载 **mpf-server / mpf-agent** 二进制（GitHub Releases 主源 + 镜像备源，sha256 校验）到 `/usr/local/bin/`
7. 渲染 `/etc/mpf/server.yaml`，安装并启动 **systemd** 服务
8. 配置**每日 `pg_dump` 备份**（保留 7 天，`/etc/cron.d/mpf-backup`）

### 装机后必做：Supabase（注册必需，约 5 分钟）

租户认证走 [Supabase](https://supabase.com)（免费套餐足够）。注册一个免费项目，
带着它的 URL 与 anon key 重跑安装脚本即可：

```bash
sudo MPF_SUPABASE_URL=https://<project-ref>.supabase.co \
     MPF_SUPABASE_ANON_KEY=<anon-key> \
     MPF_ADMIN_EMAILS=you@example.com \
     bash install.sh
```

脚本会打通全链路：JWKS 校验端点写入 `/etc/mpf/server.yaml`，Caddy 把控制台的同源
`/auth/*` 请求反代到你的项目（发布版 SPA 永远只请求自己的源站——bundle 里内嵌的公开
anon key 由网关改写为你的，真实会话 JWT 原样透传）。换 Supabase 项目时重跑脚本即可，
幂等安全。

然后打开 `http://<主机>/`（Caddy `:80`），注册账号，添加云账号，创建第一条跨云链路。

**安全提示**：控制台经 Caddy 以明文 HTTP 对外（装了认证网关后 mpf-server 只监听回环
`:8080`）。要上 HTTPS，把域名解析到主机后把 `/etc/caddy/Caddyfile` 里的 `:80` 换成
域名即可，Caddy 会自动签证书。网关 agent 需要公网可达 TCP `8883`。

## 支持的云

| 类型 | 云厂商 | 配置方式 |
|---|---|---|
| 租户凭据云 | Azure、GCP、OVH、Yandex | 开箱即用——租户在控制台录入自己的凭据 |
| 平台凭据云 | 阿里云、腾讯云、华为云、AWS、火山引擎 | 需在 `server.yaml` 配置平台侧子账号（`providers:` 段，字段说明见源码仓库 `configs/server.example.yaml` 内联注释） |

## 升级

```bash
sudo MPF_VERSION=vX.Y.Z bash install.sh
```

重跑安全：既有配置、TLS 证书、MQTT 凭据种子全部保留（配置自动备份、二进制替换、服务重启）。

## 文档

- [产品设计文档](docs/多云私网互联平台产品设计.md) — 架构、部署模式、场景、路线图

## 授权

以 [Elastic License 2.0](../LICENSE) 授权——可自由自托管、修改、再分发；**不可**将其作为托管服务提供给第三方，或移除许可/版权声明。商业闭源授权请联系作者。
