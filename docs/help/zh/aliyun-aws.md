# 阿里云与 AWS 私网互通指南

**场景**：阿里云 VPC 与 AWS VPC 私网互通。典型拓扑：阿里云香港（`ap-hongkong`）VPC（`10.0.0.0/16`）与 AWS 新加坡（`ap-southeast-1`）VPC（`172.16.0.0/16`）互访内网服务。

VPClink 在两端的指定子网内各部署一台网关虚拟机（部署在**你自己的云账号**内），两端网关经公网地址建立加密隧道承载私网流量，并自动在两端路由表中写入「对端网段 → 本端网关」路由条目。业务主机无需安装任何组件。

## 前提条件

- 两端各有 VPC 和可用子网，两端网段不重叠（AWS VPC 常用 `172.16.0.0/16` 或 `10.x.0.0/16`，注意与阿里云端错开）。
- 两端均已完成云账号授权（见第 1 步）。
- 对端子网内预留一台可 ping 的 EC2 用于验证（没有也可以先建链）。
- **AWS 子网需配置 IGW/NAT 出网**：创建时平台会为网关分配公网 IP，但子网路由需可达公网。

## 第 1 步：准备两端云账号凭据

### 阿里云端

VPClink 当前仅支持阿里云**国际站**账号。为 VPClink 创建 RAM 子账号（勾选 OpenAPI 调用访问），授予 `AliyunVPCFullAccess` 与 `AliyunECSFullAccess` 两个系统策略，保存 AccessKey ID / AccessKey Secret。

### AWS 端

登录 AWS 控制台 → **IAM** → **Users** → **Create user**，权限选择 Attach policies directly，授予 `AmazonVPCFullAccess` 与 `AmazonEC2FullAccess`；创建完成后进入用户详情 → **Security credentials** → **Create access key**（选择第三方服务场景），保存 Access key ID 与 Secret access key。

> 详细的逐步操作与最小权限说明见[云账号授权准备](credentials.md)。

## 第 2 步：创建私网链路

1. 登录 [vpclink.com](https://vpclink.com) 控制台，进入 **云账号 → 添加云账号**，分别录入两端凭据（AWS 填 Access key ID / Secret access key）。
2. 进入 **跨云私网链路 → 创建链路**：源端选阿里云香港（`ap-hongkong`）→ VPC/子网；目的端选 AWS → `ap-southeast-1` → VPC 与子网 → 下一步。
3. **确认并部署**：跨区生产环境建议 **高可用（双网关）**（专业版功能，需管理员开通资格，见[高可用组网](ha-network.md)）；AWS 网关规格可展开自定义机型选择（机型列表来自 AWS 该地域的可用规格）→ **开始部署（两端并发）**，2-5 分钟后状态变为 **已连通**。

## 第 3 步：验证连通

在源端子网主机上 `ping` AWS 子网内 EC2 的内网 IP，能 ping 通即私网互通。控制台 **拓扑** 视图可查看两端网关、加密隧道与实时丢包。

## 注意事项

- **跨区延迟与带宽**：链路经公网加密传输，延迟取决于两端地域与运营商线路，选地域时两端距离越近越好；链路带宽由两端网关的公网带宽决定，可在确认页自定义机型调整。
- AWS 对安全组出方向默认放行，通常无需调整。
- 两端网关虚拟机由各自云厂商按量计费，删除链路后一并释放。
- 路由冲突按提示授权覆盖即可；链路异常先看 **链路事件** 定位。

## 延伸阅读

- [快速上手](quickstart.md)
- [高可用（双网关）组网](ha-network.md)
- [常见问题](faq.md)

---

VPClink 免费版含 1 条标准跨云链路，注册 [vpclink.com](https://vpclink.com) 即可体验本场景。
