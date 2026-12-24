# Alibaba Cloud and Google Cloud Private Networking Guide

**Scenario**: private networking between an Alibaba Cloud VPC and a Google Cloud VPC network. Typical topology: an Alibaba Cloud VPC (`10.0.0.0/16`) and a GCP VPC (e.g. `asia-east1` Taiwan or `asia-southeast1` Singapore, CIDR `172.16.0.0/16`) accessing each other's internal services.

VPClink deploys one gateway virtual machine in the selected subnet on each end (inside **your own cloud account**). The two gateways establish an encrypted tunnel over public addresses to carry private-network traffic, and automatically write "peer CIDR → local gateway" route entries into both route tables. No components need to be installed on business hosts.

## Prerequisites

- **At least one project under the GCP account, with a Billing account attached before creating gateways** (the authorization command enables the Compute API automatically).
- A VPC with available subnets on each end; the two CIDR ranges must not overlap.
- A pingable GCP virtual machine reserved in the peer subnet for verification (you can also create the link first).

## Step 1: Prepare cloud account credentials for both ends

### Alibaba Cloud side

VPClink currently supports Alibaba Cloud **International** accounts only. Create a RAM sub-account for VPClink (check OpenAPI access), grant the `AliyunVPCFullAccess` and `AliyunECSFullAccess` system policies, and save the AccessKey ID / AccessKey Secret.

### Google Cloud side (one-click authorization via Cloud Shell)

1. Open Google **Cloud Shell**.
2. In the VPClink **Add Cloud Account → Google Cloud** dialog, click **Copy authorization command** and run it in Cloud Shell — it automatically creates a service account, grants the minimal role `compute.networkAdmin`, and exports a key JSON.
3. Open the exported key JSON file in the editor and paste the **entire file content** back into VPClink → **Create & Authorize**.

> Cloud Shell unavailable? Install the gcloud CLI locally → `gcloud auth login` → run the same command — identical result. See [Cloud account credentials](credentials.md) for details.

## Step 2: Create the private link

1. Sign in to the [vpclink.com](https://vpclink.com) console and go to **Private Links → Create Link**.
2. For the source, select Alibaba Cloud → region/VPC/subnets; for the destination, select the GCP account → region → the VPC network and subnets → Next.
3. **Confirm & Deploy**: choose the run mode — **Standard (single gateway)** or **High availability (dual gateway)** (a Pro-plan feature that requires an administrator to enable the entitlement; see [Dual-gateway HA networking](ha-network.md)) → **Deploy (both ends in parallel)**; the link status becomes **Online** in 2-5 minutes.

## Step 3: Verify connectivity

From an Alibaba Cloud ECS instance, `ping` the private IP of the GCP virtual machine. If it replies, the private networks are connected. The **Topology** view in the console shows both gateways, the encrypted tunnel and live packet loss.

## Notes

- **GCP firewall**: GCP networks deny inbound ICMP by default. Before verifying, allow ICMP and business ports from the gateway subnet / peer CIDR in the VPC firewall rules.
- Subnets of the GCP default network are created per region automatically; when using a custom network, make sure the selected region has a subnet.
- Gateway VMs on both ends are billed by the respective cloud providers on a pay-as-you-go basis and are released together when the link is deleted.
- The two CIDR ranges must not overlap; if routes conflict, follow the prompt to authorize the override.

## Further reading

- [Quick Start](quickstart.md)
- [Dual-gateway HA networking](ha-network.md)
- [FAQ](faq.md)

---

The VPClink Free plan includes 1 standard cross-cloud link. Sign up at [vpclink.com](https://vpclink.com) to try this scenario.
