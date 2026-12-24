# 阿里云与 Azure 私网互通指南

**场景**：阿里云 VPC 与 Azure Virtual network 私网互通。典型拓扑：阿里云 VPC（`10.0.0.0/16`）与 Azure「东亚 Hong Kong」VNet（`172.16.0.0/16`）互访内网服务。

VPClink 在两端的指定子网内各部署一台网关虚拟机（部署在**你自己的云账号**内），两端网关经公网地址建立加密隧道承载私网流量，并自动在两端路由表中写入「对端网段 → 本端网关」路由条目。业务主机无需安装任何组件。

## 前提条件

- **Azure 需要有效订阅**：个人 outlook 账号默认没有订阅，先在 portal.azure.com 注册订阅并绑卡。
- 两端各有 VPC/VNet 与可用子网，两端网段不重叠。
- 对端子网内预留一台可 ping 的 Azure 虚拟机用于验证（没有也可以先建链）。
- Azure 子网需具备出网能力（默认即可），网关将以公网 IP 与对端互通。

## 第 1 步：准备两端云账号凭据

### 阿里云端

VPClink 当前仅支持阿里云**国际站**账号。为 VPClink 创建 RAM 子账号（勾选 OpenAPI 调用访问），授予 `AliyunVPCFullAccess` 与 `AliyunECSFullAccess` 两个系统策略，保存 AccessKey ID / AccessKey Secret。

### Azure 端（Cloud Shell 一键授权）

1. 打开 Azure **Cloud Shell**（Bash）。
2. 在 VPClink **添加云账号 → Azure** 界面点击 **复制授权命令**，粘贴到 Cloud Shell 执行——自动创建服务主体并授予订阅 Contributor 角色。
3. 把命令输出的 JSON 粘贴回 VPClink，平台自动填充 Tenant ID / Subscription ID / Client ID / Client Secret → **创建并授权**。

> Cloud Shell 打不开？本地安装 Azure CLI（`winget install -e --id Microsoft.AzureCLI`）→ `az login` → 执行同一命令，效果相同。详见[云账号授权准备](credentials.md)。

## 第 2 步：创建私网链路

1. 登录 [vpclink.com](https://vpclink.com) 控制台，进入 **跨云私网链路 → 创建链路**。
2. 源端选阿里云 → 地域/VPC/子网；目的端选 Azure 账号 → 选择区域（如 Southeast Asia）→ Virtual network 与子网 → 下一步。
3. **确认并部署**：运行模式选 **标准（单网关）** 或 **高可用（双网关）**（专业版功能，需管理员开通资格，见[高可用组网](ha-network.md)）→ **开始部署（两端并发）**，2-5 分钟后状态变为 **已连通**。

## 第 3 步：验证连通

在阿里云 ECS 上 `ping` Azure 虚拟机的内网 IP，能 ping 通即私网互通。控制台 **拓扑** 视图可查看两端网关、加密隧道与实时丢包。

## 注意事项

- Azure 区域名与显示名差异较大，选择时认准页面上的中文/英文显示名（如「东亚 Hong Kong」）。
- 两端网关虚拟机由各自云厂商按量计费，删除链路后一并释放。
- 两端网段不能重叠；路由冲突按提示授权覆盖即可。
- 链路状态异常时，先看 **链路事件** 列表定位。

## 延伸阅读

- [快速上手](quickstart.md)
- [高可用（双网关）组网](ha-network.md)
- [常见问题](faq.md)

---

VPClink 免费版含 1 条标准跨云链路，注册 [vpclink.com](https://vpclink.com) 即可体验本场景。
