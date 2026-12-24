# VPCLink — 跨云私网互联平台（自托管）

VPCLink 通过加密 WireGuard 隧道打通跨云厂商的 VPC 私网——分钟级开通，数据面流量全程不离开你自己的云账号。

[官网](https://vpclink.com) · [帮助文档](docs/help/zh/quickstart.md) · [版本发布](https://github.com/vpclink/vpclink/releases) · [社区讨论](https://github.com/vpclink/vpclink/discussions)

## 核心能力

与 [vpclink.com](https://vpclink.com) 官网同款能力集：

| 能力 | 说明 |
|---|---|
| **L3 私网链路** | VPC 间三层路由打通，跨云子网像同一内网互访 |
| **L2 二层链路** | 二层网络打通，迁移与容灾保持 IP 不变 |
| **高可用** | 主备网关热待命，故障自动接管，对端路由零变更 |
| **实时链路监控** | 隧道质量实时探测，丢包与异常即时可见 |

**三大核心能力**——不只是连通，更稳、更快、更直：

1. **双机高可靠**——网关双机热备，故障秒级自动接管，业务无感不中断。
2. **网络加速**——自研智能加速算法，丢包自动修复，跨云传输平稳提速。
3. **专线加速**——端到端专用加速通道，直达对端，绕开公网拥堵与绕行。

## 工作原理

```
┌────────────────────────────────────────────────────────────────────────┐
│ 控制面（自托管，单机）                                                 │
│   mpf-server + PostgreSQL + EMQX 5.8                                   │
│   控制台 SPA 内嵌于单个 Go 二进制；Caddy 认证网关（Supabase）          │
└───────────────────────────────┬────────────────────────────────────────┘
                                │ MQTT over TLS（仅管理通道）
        ┌───────────────────────┴───────────────────────┐
        ▼                                               ▼
┌─────────── 云 A ──────────────┐         ┌─────────── 云 B ──────────────┐
│ VPC（业务子网）               │         │ VPC（业务子网）               │
│  ┌────────┐  ┌────────┐       │         │     ┌────────┐                │
│  │ 主网关 │  │ 备网关 │       │◄─WG───►│     │  网关  │                │
│  └───┬────┘  └────────┘       │  公网   │     └───┬────┘                │
│      └──── BGP 路由 ───────────┼─隧道───┼─────────┘                     │
└───────────────────────────────┘         └───────────────────────────────┘
```

- **控制面只推配置**：你 VPC 内的网关之间直接走 WireGuard 加密隧道——数据面与控制面完全解耦。
- **凭据全部是你自己的**：所有云商均由你自己的云凭据（AK/SK）驱动，网关创建在**你自己的**云账号内，随时可释放。

## 四步开通

1. **注册账号**——邮箱注册即可开始使用。
2. **添加云账号**——使用云子账号 AK/SK 完成授权。
3. **选择两端 VPC**——挑选要连接的云、地域与子网。
4. **一键打通**——平台自动部署网关与路由。

## 典型场景

| 场景 | 说明 |
|---|---|
| **跨云容灾与备份** | 核心系统跨云互备，故障时分钟级切换 |
| **混合云 / 多地域组网** | 多地业务组成一张私网，统一互访 |
| **多云业务互联** | 数据库、中间件跨云直连，低延迟互访 |

## 安全与合规

- **加密传输**——跨云流量全程加密隧道传输，公网不可读。
- **最小权限**——建议使用仅含网关部署所需权限的云子账号 AK/SK，授权可随时撤销。
- **资源自持**——网关与链路资源创建在你自己的云账号内，随时可释放。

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

**九家云商全部使用你自己的云凭据**——没有任何「平台代管账号」。Azure / GCP / OVH /
Yandex 在控制台按租户录入；阿里云 / 腾讯云 / 华为云 / AWS / 火山引擎 在 `server.yaml`
`providers:` 段一次性配置（同样是运营者自己的云账号凭据，字段说明见源码仓库
`configs/server.example.yaml` 内联注释）。

| 凭据录入位置 | 云厂商 |
|---|---|
| 控制台，按租户录入（每个用户带自己的 AK/SK） | Azure、GCP、OVH Cloud、Yandex Cloud |
| `server.yaml` `providers:`（运营者级，仍是你自己的云账号） | 阿里云、腾讯云、华为云、AWS、火山引擎 |

## 升级

```bash
sudo MPF_VERSION=vX.Y.Z bash install.sh
```

重跑安全：既有配置、TLS 证书、MQTT 凭据种子全部保留（配置自动备份、二进制替换、服务重启）。

## 文档

完整用户帮助文档随本仓库分发（与 [vpclink.com 帮助中心](https://vpclink.com/help/quickstart)同源）：

**快速上手**

- [快速上手：第一条跨云链路](docs/help/zh/quickstart.md)
- [云账号授权准备](docs/help/zh/credentials.md)

**互通场景**

- [阿里云 ↔ 腾讯云](docs/help/zh/aliyun-tencent.md) · [↔ 华为云](docs/help/zh/aliyun-huawei.md) · [↔ AWS](docs/help/zh/aliyun-aws.md) · [↔ Azure](docs/help/zh/aliyun-azure.md) · [↔ Google Cloud](docs/help/zh/aliyun-gcp.md)
- [腾讯云 ↔ 华为云](docs/help/zh/tencent-huawei.md) · [OVH Cloud ↔ Google Cloud](docs/help/zh/ovh-gcp.md) · [Yandex Cloud ↔ Google Cloud](docs/help/zh/yandex-gcp.md)

**进阶**

- [同一朵云内跨 VPC 私网互通](docs/help/zh/samecloud-vpc.md)
- [高可用（双网关）组网](docs/help/zh/ha-network.md)

**参考**

- [常见问题](docs/help/zh/faq.md)

全部文档中英双语——英文版位于 [docs/help/en/](docs/help/en/quickstart.md)。

问题与反馈：[GitHub Discussions](https://github.com/vpclink/vpclink/discussions) · 联系：vpclink@outlook.com

## 授权

以 [Elastic License 2.0](LICENSE) 授权——可自由自托管、修改、再分发；**不可**将其作为托管服务提供给第三方，或移除许可/版权声明。商业闭源授权请联系作者。
