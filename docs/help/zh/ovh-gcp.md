# OVH Cloud 与 Google Cloud 私网互通指南

**场景**：OVH Cloud Private Network 与 Google Cloud VPC network 私网互通。典型拓扑：OVH 欧洲主流地域（`GRA11` 鲁贝 / `SBG5` 斯特拉斯堡）Private Network 与 GCP VPC（如 `asia-east1`、`europe-west1`）互访内网服务。

VPClink 在两端的指定子网内各部署一台网关虚拟机（部署在**你自己的云账号**内），两端网关经公网地址建立加密隧道承载私网流量，并自动写入两端路由。业务主机无需安装任何组件。

## 前提条件

- **OVH**：已有 Public Cloud 云项目（Service Name，形如 `pn-xxxxxx`），且 **vRack 已与云项目关联**（OVH 私网必须建在 vRack 内——未关联时建站实例会报 `Network ... not reachable` 400）。
- **GCP**：账号下至少一个项目，建站前绑定 Billing 账单账户。
- 两端网段不重叠；对端子网内各预留一台可 ping 的主机用于验证。

## 第 1 步：准备两端云账号凭据

### OVH Cloud 端（API 三件套）

1. 确认账号所属站点（看登录门户域名：欧洲站 `www.ovhcloud.com` / 国际站 `us.ovhcloud.com` / 加拿大站 `www.ovh.com/ca/en`），OVH 按站点独立运营、资源互不互通。
2. 到对应站点 createToken 页（欧洲站 `https://eu.api.ovh.com/createToken/`）生成 **Application Key / Application Secret / Consumer Key**，Rights 需逐条包含 `/me`、`/cloud/project`、`/cloud/project/*`（GET/POST/PUT/DELETE）与 `/vrack`、`/vrack/*/cloudProject` 共 8 条授权。
3. vRack 未开通时：控制台 → Bare Metal Cloud → vRack（免费下单）→ Associate a service → 选择你的 Public Cloud 项目。

> 8 条授权的用途明细见[云账号授权准备](credentials.md)。授权时选择账号所属站点，选错平台会自动换站重试并纠正。

### Google Cloud 端（Cloud Shell 一键授权）

打开 Google **Cloud Shell**，在 VPClink **添加云账号 → Google Cloud** 点击 **复制授权命令** 执行——自动创建服务账号、授予 `compute.networkAdmin` 并导出密钥 JSON；把整个 JSON 文件内容粘贴回 VPClink 完成授权。

## 第 2 步：创建私网链路

1. 登录 [vpclink.com](https://vpclink.com) 控制台，分别录入两端云账号后，进入 **跨云私网链路 → 创建链路**。
2. 源端选 OVH Cloud 账号 → 地域（如 `GRA11` / `SBG5`）→ Public Cloud 项目下的 Private Network 与子网；目的端选 GCP 账号 → 地区 → VPC network 与子网。
3. **确认并部署**：标准（单网关）与高可用（双网关）均支持（高可用为专业版功能，需管理员开通资格，见[高可用组网](ha-network.md)）；网关规格可自定义，留空用平台默认 → **开始部署（两端并发）**，2-5 分钟后状态变为 **已连通**。

## 第 3 步：验证连通

在 OVH 实例上 `ping` 对端子网主机的内网 IP，能 ping 通即私网互通。控制台 **拓扑** 视图可查看两端网关、加密隧道与实时丢包。

## 注意事项

- OVH 的 Private Network 按地域生效，确认所选网络已在目标地域。
- GCP 网络默认拒绝 ICMP 入站，验证前先放行来自网关子网/对端网段的 ICMP 与业务端口。
- OVH / GCP 网关虚拟机由各自云厂商按量计费，费用与 VPClink 订阅相互独立；删除链路后一并释放。
- 链路状态异常时，先看 **链路事件** 列表定位。

## 延伸阅读

- [快速上手](quickstart.md)
- [Yandex Cloud 与 Google Cloud 私网互通](yandex-gcp.md)
- [高可用（双网关）组网](ha-network.md)
- [常见问题](faq.md)

---

VPClink 免费版含 1 条标准跨云链路，注册 [vpclink.com](https://vpclink.com) 即可体验本场景。
