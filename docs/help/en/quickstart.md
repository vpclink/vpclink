# Quick Start: Your First Cross-Cloud Private Link in 10 Minutes

This tutorial walks you through a complete cross-cloud private network setup on VPClink: authorize a cloud account → create a link → verify connectivity. It uses "Alibaba Cloud ↔ Tencent Cloud" as the example; the steps are identical for any other provider pair — just pick different cloud accounts on each end.

## Before you start

- A VPClink account (don't have one? [Sign up](https://vpclink.com/sign-up) — email verification and you're in).
- One VPC with available subnets on each of the two clouds (e.g. a VPC in Alibaba Cloud Hong Kong and one in Tencent Cloud Hong Kong).
- A programmatic-access sub-account on each cloud (AccessKey ID / AccessKey Secret). If you don't have them yet, see [Cloud Account Credentials](credentials.md) — it takes a few minutes.
- Prefer non-overlapping CIDR ranges on the two ends (e.g. `10.0.0.0/16` and `10.2.0.0/16`) to avoid route conflicts.

> Note: gateway virtual machines are deployed **inside your own cloud account** and billed by the cloud provider; VPClink only charges the platform subscription. When you delete a link, gateways created by the platform are released together — no lingering provider charges.

## Step 1: Add and authorize cloud accounts

1. Sign in at [vpclink.com](https://vpclink.com) and open the console.
2. Click **Cloud Accounts** in the left navigation, then **Add Cloud Account**.
3. Select the provider (e.g. Alibaba Cloud), and give it a recognizable name (e.g. Production Alibaba).
4. Enter the sub-account's **AccessKey ID** and **AccessKey Secret**, then click **Create & Authorize**.
5. Repeat for the second cloud.

Once authorized, the account shows **Authorized** in the list.

> Note: AK/SK are used only to create the resources a link needs (gateway VMs, security groups, routes) inside your own account, and are stored encrypted. Use a dedicated sub-account with only VPC/ECS/security-group permissions; you can revoke it any time in your cloud console.

## Step 2: Create the cross-cloud private link

1. Click **Private Links** in the left navigation, then **Create Link**.
2. **Step 1 · Source**: enter a link name (e.g. office-to-prod) → select provider and account → select region → select VPC → check the subnets to connect (multiple allowed; gateways will be deployed in the selected subnets) → click **Next: Destination**.
3. **Step 2 · Destination**: pick the other cloud's account, region, VPC and subnets (the destination cannot be the same VPC as the source) → click **Next: Confirm**.
4. **Step 3 · Confirm & Deploy**: review both ends; choose the run mode (**Single** or **Dual (HA)** — pick Single for a first trial); leave gateway specs empty for platform defaults → click **Deploy (both ends in parallel)**.

Deployment runs on both ends in parallel and **usually finishes in 2-5 minutes**. Live progress and per-stage timing are in **Operation Log** at the top-right of the page.

## Step 3: Confirm the link status

- In the link list, the status changes from **Deploying** to **Online** when the tunnel is up.
- Click **Topology** to see both gateways, the encrypted tunnel, routes the platform wrote automatically, and live link quality (packet loss).

## Step 4: Verify business connectivity

From any host in the source subnet, ping the private IP of a host in the destination subnet (e.g. on an Alibaba Cloud ECS, `ping 10.2.1.7` — a Tencent Cloud CVM's private IP). If it replies, the two private networks are connected — you can now reach databases and internal services as if they were on the same LAN.

> Note: if the ping fails, first make sure the peer host exists and its security group allows the traffic, then check the link status and **Link Events** for anomalies.

## If deployment fails

- Open **Operation Log** (top-right) for per-stage timing and the failure reason.
- The most common failure is a **route conflict**: the platform never modifies your route tables without consent. Follow the prompt to either **Authorize Override** (the platform replaces conflicting entries and continues) or delete the conflicting routes manually in your cloud console and click **Retry**.
- You can re-deploy from the link list at any time.

## What's next

- [Cloud account credentials: sub-account & AK/SK guide](credentials.md)
- [Interconnect scenario guides: Alibaba/Tencent/Huawei Cloud · AWS/Azure/GCP · OVH/Yandex and more](aliyun-tencent.md)
- [Need higher availability? Dual-gateway HA networking](ha-network.md)
- [FAQ](faq.md)
