# Alibaba Cloud and Tencent Cloud Private Networking Guide

**Scenario**: private networking between an Alibaba Cloud VPC and a Tencent Cloud VPC. Typical topology: an Alibaba Cloud Hong Kong (`ap-hongkong`) VPC (`10.0.0.0/16`) and a Tencent Cloud Hong Kong (`ap-hongkong`) VPC (`10.2.0.0/16`) accessing each other's internal services.

VPClink deploys one gateway virtual machine in the selected subnet on each end (inside **your own cloud account**). The two gateways establish an encrypted tunnel over public addresses to carry private-network traffic, and automatically write "peer CIDR → local gateway" route entries into both VPC route tables. No components need to be installed on business hosts.

## Prerequisites

- One VPC with available subnets on each cloud; the two CIDR ranges must not overlap.
- Cloud account authorization completed on both clouds (see Step 1).
- One pingable host reserved in each subnet for verification (you can also create the link first and verify later).
- The subnets hosting the gateways on both ends must have internet access (the gateways establish the encrypted tunnel over public addresses).

## Step 1: Prepare cloud account credentials for both ends

### Alibaba Cloud side

VPClink currently supports Alibaba Cloud **International** accounts only. Create a RAM sub-account for VPClink (check OpenAPI access), grant the `AliyunVPCFullAccess` and `AliyunECSFullAccess` system policies, and save the AccessKey ID / AccessKey Secret.

### Tencent Cloud side

VPClink currently supports Tencent Cloud **International** accounts only. In Access Management (CAM), create a sub-user with programmatic access, attach the `QcloudVPCFullAccess` and `QcloudCVMFullAccess` policies, and save the SecretId / SecretKey.

> For detailed step-by-step instructions and least-privilege guidance, see [Cloud account credentials](credentials.md). Use a dedicated sub-account instead of root-account AK/SK; authorization can be revoked any time in your cloud console.

## Step 2: Create the private link

1. Sign in to the [vpclink.com](https://vpclink.com) console and go to **Private Links → Create Link**.
2. **Step 1 · Source**: enter a link name → select Alibaba Cloud → Hong Kong region (`ap-hongkong`) → the VPC → check the subnets (multiple allowed; the platform deploys gateways in the selected subnets) → Next.
3. **Step 2 · Destination**: select Tencent Cloud → Hong Kong region (`ap-hongkong`) → the VPC and subnets → Next.
4. **Step 3 · Confirm & Deploy**: choose the run mode — **Standard (single gateway)** suits testing and general workloads; production environments should use **High availability (dual gateway)** (a Pro-plan feature that requires an administrator to enable the entitlement; see [Dual-gateway HA networking](ha-network.md)). Gateway specs can be adjusted under **Custom instance type**; leave empty for platform defaults → **Deploy (both ends in parallel)**.

Deployment runs on both ends in parallel and **usually completes in 2-5 minutes**; the link status becomes **Online**.

## Step 3: Verify connectivity

From an Alibaba Cloud ECS instance, `ping` the private IP of a Tencent Cloud CVM (e.g. `10.2.1.7`). If it replies, the private networks are connected — both ends can reach databases and internal services as if on the same LAN. You can also open the **Topology** view in the console to see both gateways, the encrypted tunnel and live packet loss.

## Notes

- Gateway VMs on both ends are billed by the respective cloud providers on a pay-as-you-go basis, independent of the VPClink subscription; deleting the link releases them together.
- Link traffic is encrypted between the two gateways over their public addresses; the subnets hosting the gateways must have internet access.
- The two CIDR ranges must not overlap. If an existing route conflicts with the auto-written route, the platform flags it for confirmation — follow the prompt to authorize the override.
- If the link status is abnormal, check the **Link Events** list first to pinpoint the cause (e.g. agent offline, tunnel handshake timeout).

## Further reading

- [Quick Start: your first cross-cloud link](quickstart.md)
- [Dual-gateway HA networking](ha-network.md)
- [FAQ](faq.md)

---

The VPClink Free plan includes 1 standard cross-cloud link. Sign up at [vpclink.com](https://vpclink.com) to try this scenario.
