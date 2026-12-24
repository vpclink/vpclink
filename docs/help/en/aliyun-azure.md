# Alibaba Cloud and Azure Private Networking Guide

**Scenario**: private networking between an Alibaba Cloud VPC and an Azure virtual network. Typical topology: an Alibaba Cloud VPC (`10.0.0.0/16`) and an Azure East Asia (Hong Kong) VNet (`172.16.0.0/16`) accessing each other's internal services.

VPClink deploys one gateway virtual machine in the selected subnet on each end (inside **your own cloud account**). The two gateways establish an encrypted tunnel over public addresses to carry private-network traffic, and automatically write "peer CIDR → local gateway" route entries into both route tables. No components need to be installed on business hosts.

## Prerequisites

- **Azure requires an active subscription**: personal outlook accounts have none by default — register a subscription and attach a card at portal.azure.com first.
- A VPC/VNet with available subnets on each end; the two CIDR ranges must not overlap.
- A pingable Azure virtual machine reserved in the peer subnet for verification (you can also create the link first).
- Azure subnets must have internet egress (the default is fine); the gateway communicates with the peer over a public IP.

## Step 1: Prepare cloud account credentials for both ends

### Alibaba Cloud side

VPClink currently supports Alibaba Cloud **International** accounts only. Create a RAM sub-account for VPClink (check OpenAPI access), grant the `AliyunVPCFullAccess` and `AliyunECSFullAccess` system policies, and save the AccessKey ID / AccessKey Secret.

### Azure side (one-click authorization via Cloud Shell)

1. Open Azure **Cloud Shell** (Bash).
2. In the VPClink **Add Cloud Account → Azure** dialog, click **Copy authorization command** and run it in Cloud Shell — it automatically creates the service principal and grants the subscription Contributor role.
3. Paste the command's JSON output back into VPClink; the platform auto-fills Tenant ID / Subscription ID / Client ID / Client Secret → **Create & Authorize**.

> Cloud Shell unavailable? Install Azure CLI locally (`winget install -e --id Microsoft.AzureCLI`) → `az login` → run the same command — identical result. See [Cloud account credentials](credentials.md) for details.

## Step 2: Create the private link

1. Sign in to the [vpclink.com](https://vpclink.com) console and go to **Private Links → Create Link**.
2. For the source, select Alibaba Cloud → region/VPC/subnets; for the destination, select the Azure account → region (e.g. Southeast Asia) → the virtual network and subnets → Next.
3. **Confirm & Deploy**: choose the run mode — **Standard (single gateway)** or **High availability (dual gateway)** (a Pro-plan feature that requires an administrator to enable the entitlement; see [Dual-gateway HA networking](ha-network.md)) → **Deploy (both ends in parallel)**; the link status becomes **Online** in 2-5 minutes.

## Step 3: Verify connectivity

From an Alibaba Cloud ECS instance, `ping` the private IP of the Azure virtual machine. If it replies, the private networks are connected. The **Topology** view in the console shows both gateways, the encrypted tunnel and live packet loss.

## Notes

- Azure region names differ noticeably from their display names — when selecting, go by the display name shown on the page (e.g. East Asia (Hong Kong)).
- Gateway VMs on both ends are billed by the respective cloud providers on a pay-as-you-go basis and are released together when the link is deleted.
- The two CIDR ranges must not overlap; if routes conflict, follow the prompt to authorize the override.
- If the link status is abnormal, check the **Link Events** list first.

## Further reading

- [Quick Start](quickstart.md)
- [Dual-gateway HA networking](ha-network.md)
- [FAQ](faq.md)

---

The VPClink Free plan includes 1 standard cross-cloud link. Sign up at [vpclink.com](https://vpclink.com) to try this scenario.
