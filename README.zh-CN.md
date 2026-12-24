# VPCLink — 多云私网互联平台（自托管）

一键打通跨云私网。在阿里云、腾讯云、华为云、火山引擎、AWS、Azure、GCP、OVH Cloud 与 Yandex Cloud 之间建立加密私网链路：平台自动部署网关并建立加密隧道，业务 VPC 无需暴露公网端口。

[官网](https://vpclink.com) · [帮助文档](docs/help/zh/quickstart.md) · [版本发布](https://github.com/vpclink/vpclink/releases) · [社区讨论](https://github.com/vpclink/vpclink/discussions)

## 核心能力

| 能力 | 说明 |
|---|---|
| **L3 私网链路** | VPC 间三层路由打通，跨云子网像同一内网互访。 |
| **L2 二层链路** | 二层网络打通，迁移与容灾保持 IP 不变。 |
| **高可用** | 主备网关热待命，故障自动接管，对端路由零变更。 |
| **实时链路监控** | 隧道质量实时探测，丢包与异常即时可见。 |

**三大核心能力**——不只是连通，更稳、更快、更直：

1. **双机高可靠**——网关双机热备，故障秒级自动接管，业务无感不中断。
2. **网络加速**——自研智能加速算法，丢包自动修复，跨云传输平稳提速。
3. **专线加速**——为您建立端到端专用加速通道，直达对端，绕开公网拥堵与绕行。

## 工作原理

网关落在您自己的 VPC 内，两端网关经公网建立加密隧道，互通路由由平台自动下发。

```
┌────────────────────────────────────────────────────────────────────────┐
│ 控制面（自托管，单机）                                                 │
│   mpf-server + PostgreSQL + EMQX 5.8（账号注册管理走 Caddy + Supabase）│
│   控制台 SPA 内嵌于单个 Go 二进制                                      │
└───────────────────────────────┬────────────────────────────────────────┘
                                │ MQTT over TLS（仅管理通道）
        ┌───────────────────────┴───────────────────────┐
        ▼                                               ▼
┌─────────── 云 A ──────────────┐         ┌─────────── 云 B ──────────────┐
│ VPC（您的业务子网）           │         │ VPC（您的业务子网）           │
│  ┌────────┐  ┌────────┐       │         │     ┌────────┐                │
│  │ 主网关 │  │ 备网关 │       │◄公网加密隧道►│    │ 互通网关 │             │
│  └───┬────┘  └────────┘       │         │     └───┬────┘                │
│      └── 互通路由自动下发 ─────┼─────────┼─────────┘                     │
└───────────────────────────────┘         └───────────────────────────────┘
```

- 网关部署在您自己的 VPC 内。
- 两端网关经公网建立加密隧道。
- 互通路由自动下发，子网互访。
- 控制面只推配置：数据面流量全程不经过控制面。
- 云资源全部运行在您自己的云账号内，相关费用由您直接向云厂商支付。

## 四步开通

1. **注册账号**——邮箱注册即可开始试用。
2. **添加云账号**——使用云子账号 AK/SK 完成授权。
3. **选择两端 VPC**——挑选要连接的云、地域与子网。
4. **一键打通**——平台自动部署网关与路由。

## 典型场景

| 场景 | 说明 |
|---|---|
| **跨云容灾与备份** | 核心系统跨云互备，故障时分钟级切换。 |
| **混合云 / 多地域组网** | 多地业务组成一张私网，统一互访。 |
| **多云业务互联** | 数据库、中间件跨云直连，低延迟互访。 |

## 安全与合规

三层防线：加密传输、最小权限、资源自持。

- **加密传输**——跨云流量全程加密隧道传输，公网不可读。
- **最小权限**——建议使用仅含网关部署所需权限的云子账号 AK/SK，授权可随时撤销。
- **资源自持**——网关与链路资源创建在您自己的云账号内，随时可释放。

## 支持的云

阿里云、腾讯云、华为云、火山引擎、AWS、Azure、GCP、OVH Cloud、Yandex Cloud——九家云商**开箱即用**，全部使用租户自己的云凭据：用户在控制台「添加云账号」录入自己的 AK/SK（或一键授权），网关创建在用户自己的云账号内。

**部署者无需在 `server.yaml` 配置任何云账号**——云凭据只由租户在控制台录入，安装脚本已把九家云全部启用。各云授权准备见[云账号授权准备](docs/help/zh/credentials.md)。

## 自托管部署

本仓库提供开箱即用的自托管发行版：一个 Go 二进制（内嵌控制台）+ 安装脚本 + 帮助文档，无源码依赖。

**前置条件**：一台全新的 Debian 12 / Ubuntu 22.04+ 主机（linux/amd64），root 权限。域名可选——无域名时自动生成自签 CA，网关 agent 装机时自动信任。

```bash
sudo bash install.sh
# 有域名时：
sudo MPF_DOMAIN=mqtt.example.com bash install.sh
```

安装脚本自动完成：

1. apt 安装 **PostgreSQL**，并安装 **EMQX 5.8**（与生产同款 MQTT broker）
2. 创建 `mpf` 数据库与角色，DSN + 主密钥写入 `/etc/mpf/`
3. 生成**自签 CA + MQTT 服务端证书**（`/etc/mpf/certs/`）
4. 配置 **EMQX**：公网 `8883` TLS（网关 agent 管理通道）+ 回环 `1883`（控制面）；每网关凭据由 mpf-server 动态预配
5. 下载 **mpf-server / mpf-agent** 二进制（GitHub Releases 主源 + 镜像备源，sha256 校验）
6. 渲染 `/etc/mpf/server.yaml`，安装并启动 **systemd** 服务
7. 配置**每日 `pg_dump` 备份**（保留 7 天）

### 装机后必做：账号注册管理（Supabase，约 5 分钟）

控制台的账号注册与登录由 [Supabase](https://supabase.com) 提供（免费套餐足够）。注册一个免费项目，带着它的 URL 与 anon key 重跑安装脚本即可：

```bash
sudo MPF_SUPABASE_URL=https://<project-ref>.supabase.co \
     MPF_SUPABASE_ANON_KEY=<anon-key> \
     MPF_ADMIN_EMAILS=you@example.com \
     bash install.sh
```

脚本会自动装好 **Caddy** 并打通全链路：控制台同源的 `/auth/*` 注册登录请求转发到您自己的 Supabase 项目，JWKS 校验端点写入 `/etc/mpf/server.yaml`。换 Supabase 项目时重跑脚本即可，幂等安全。

然后打开 `http://<主机>/`（Caddy `:80`），注册账号、添加云账号，创建第一条跨云链路。

**安全提示**：控制台经 Caddy 以明文 HTTP 对外。要上 HTTPS，把域名解析到主机后把 `/etc/caddy/Caddyfile` 里的 `:80` 换成域名即可，Caddy 会自动签证书。网关 agent 需要公网可达 TCP `8883`。

### 升级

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

## 授权

以 [Elastic License 2.0](LICENSE) 授权——可自由自托管、修改、再分发；**不可**将其作为托管服务提供给第三方，或移除许可/版权声明。商业闭源授权请联系作者。

---

VPClink 使用您授权的云凭据，在您自己的云账号内创建与管理网关资源；跨云流量经加密隧道端到端传输，平台不经手业务数据。

问题与反馈：[GitHub Discussions](https://github.com/vpclink/vpclink/discussions) · 联系邮箱：vpclink@outlook.com
