# Alibaba Cloud and Huawei Cloud Private Networking Guide

**Scenario**: private networking between an Alibaba Cloud VPC and a Huawei Cloud VPC. Typical topology: an Alibaba Cloud VPC (`10.0.0.0/16`) and a Huawei Cloud Hong Kong (`ap-southeast-1`) VPC (`10.2.0.0/16`) accessing each other's internal services.

VPClink deploys one gateway virtual machine in the selected subnet on each end (inside **your own cloud account**). The two gateways establish an encrypted tunnel over public addresses to carry private-network traffic, and automatically write "peer CIDR → local gateway" route entries into both VPC route tables. No components need to be installed on business hosts.

## Prerequisites

- One VPC with available subnets on each cloud; the two CIDR ranges must not overlap.
- Cloud account authorization completed on both clouds (see Step 1).
- One pingable host reserved in each subnet for verification (you can also create the link first and verify later).
- The subnets hosting the gateways on both ends must have internet access.

## Step 1: Prepare cloud account credentials for both ends

### Alibaba Cloud side

VPClink currently supports Alibaba Cloud **International** accounts only. Create a RAM sub-account for VPClink (check OpenAPI access), grant the `AliyunVPCFullAccess` and `AliyunECSFullAccess` system policies, and save the AccessKey ID / AccessKey Secret.

### Huawei Cloud side

VPClink currently supports Huawei Cloud **International** accounts only. In Identity and Access Management (IAM), create a user with programmatic access, grant `VPC FullAccess` and `ECS FullAccess`, then add an access key under Security Settings and download the credentials file — the Access Key Id / Secret Access Key in it are the AK/SK.

> For detailed step-by-step instructions and least-privilege guidance, see [Cloud account credentials](credentials.md).

## Step 2: Create the private link

1. Sign in to the [vpclink.com](https://vpclink.com) console and go to **Private Links → Create Link**.
2. **Step 1 · Source**: select Alibaba Cloud → region → VPC → check the subnets → Next.
3. **Step 2 · Destination**: select Huawei Cloud → `ap-southeast-1` (Hong Kong) → VPC/subnets → Next.
4. **Step 3 · Confirm & Deploy**: choose the run mode — **Standard (single gateway)** or **High availability (dual gateway)** (a Pro-plan feature that requires an administrator to enable the entitlement; see [Dual-gateway HA networking](ha-network.md)). Gateway specs can be customized; leave empty for platform defaults → **Deploy (both ends in parallel)**; the link status becomes **Online** in 2-5 minutes.

## Step 3: Verify connectivity

From an Alibaba Cloud ECS instance, `ping` the private IP of a Huawei Cloud ECS instance. If it replies, the private networks are connected. The **Topology** view in the console shows both gateways, the encrypted tunnel and live packet loss.

## Notes

- Some Huawei Cloud regions offer a limited instance selection. If the instance list is empty on the confirm page, switch to a mainstream region such as `ap-southeast-1` (Hong Kong) or `ap-southeast-3` (Singapore).
- Gateway VMs on both ends are billed by the respective cloud providers on a pay-as-you-go basis and are released together when the link is deleted.
- The two CIDR ranges must not overlap; if routes conflict, follow the prompt to authorize the override.
- If the link status is abnormal, check the **Link Events** list first.

## Further reading

- [Quick Start](quickstart.md)
- [Dual-gateway HA networking](ha-network.md)
- [FAQ](faq.md)

---

The VPClink Free plan includes 1 standard cross-cloud link. Sign up at [vpclink.com](https://vpclink.com) to try this scenario.
