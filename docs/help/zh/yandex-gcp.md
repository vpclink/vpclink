# Yandex Cloud 与 Google Cloud 私网互通指南

**场景**：Yandex Cloud VPC 与 Google Cloud VPC network 私网互通。典型拓扑：Yandex 莫斯科（`ru-central1`）VPC 与 GCP VPC（如 `europe-west1` 比利时、`asia-east1` 台湾）互访内网服务。

VPClink 在两端的指定子网内各部署一台网关虚拟机（部署在**你自己的云账号**内），两端网关经公网地址建立加密隧道承载私网流量，并自动在两端路由表中写入「对端网段 → 本端网关」路由条目。业务主机无需安装任何组件。

## 前提条件

- **Yandex**：已有可用的**目录（folder）**（控制台任意资源页 URL 中 `folders/<...>` 一段即 folder_id）。
- **GCP**：账号下至少一个项目，建站前绑定 Billing 账单账户。
- 两端网段不重叠；对端子网内各预留一台可 ping 的主机用于验证。

## 第 1 步：准备两端云账号凭据

### Yandex Cloud 端（服务账号 authorized key）

Yandex Cloud 以**目录**为授权边界。为目标目录创建服务账号并签发 authorized key，推荐绑定 `vpc.admin` + `compute.admin` + `vpc.user` 三个角色：

```bash
yc iam service-account create --name vpclink-sa
yc resource-manager folder add-access-binding <folder_id> \
  --service-account-id <sa_id> --role vpc.admin
yc resource-manager folder add-access-binding <folder_id> \
  --service-account-id <sa_id> --role compute.admin
yc resource-manager folder add-access-binding <folder_id> \
  --service-account-id <sa_id> --role vpc.user
yc iam access-key create --service-account-name vpclink-sa
```

保存 authorized_key.json，回到 VPClink **添加云账号 → Yandex Cloud**，粘贴 JSON 全文并填入 folder_id 完成授权。详细步骤见[云账号授权准备](credentials.md)。

### Google Cloud 端（Cloud Shell 一键授权）

打开 Google **Cloud Shell**，在 VPClink **添加云账号 → Google Cloud** 点击 **复制授权命令** 执行——自动创建服务账号、授予 `compute.networkAdmin` 并导出密钥 JSON；把整个 JSON 文件内容粘贴回 VPClink 完成授权。

## 第 2 步：创建私网链路

1. 登录 [vpclink.com](https://vpclink.com) 控制台，分别录入两端云账号后，进入 **跨云私网链路 → 创建链路**。
2. 源端选 Yandex Cloud 账号 → 目标目录 → 地域（如 `ru-central1`）→ cloud / VPC 与子网；目的端选 GCP 账号 → 地区 → VPC network 与子网。
3. **确认并部署**：标准（单网关）与高可用（双网关）均支持（高可用为专业版功能，需管理员开通资格，见[高可用组网](ha-network.md)）；网关规格可自定义，留空用平台默认 → **开始部署（两端并发）**，2-5 分钟后状态变为 **已连通**。

## 第 3 步：验证连通

在 Yandex 虚拟机上 `ping` 对端子网主机的内网 IP，能 ping 通即私网互通。控制台 **拓扑** 视图可查看两端网关、加密隧道与实时丢包。

## 注意事项

- Yandex 资源按目录隔离，授权按目录生效；**子网与网关须同地域**。
- GCP 网络默认拒绝 ICMP 入站，验证前先放行来自网关子网/对端网段的 ICMP 与业务端口。
- 两端网关虚拟机由各自云厂商按量计费，删除链路后一并释放。
- 链路状态异常时，先看 **链路事件** 列表定位。

## 延伸阅读

- [快速上手](quickstart.md)
- [OVH Cloud 与 Google Cloud 私网互通](ovh-gcp.md)
- [高可用（双网关）组网](ha-network.md)
- [常见问题](faq.md)

---

VPClink 免费版含 1 条标准跨云链路，注册 [vpclink.com](https://vpclink.com) 即可体验本场景。
