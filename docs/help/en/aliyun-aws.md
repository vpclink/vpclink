# Alibaba Cloud and AWS Private Networking Guide

**Scenario**: private networking between an Alibaba Cloud VPC and an AWS VPC. Typical topology: an Alibaba Cloud Hong Kong (`ap-hongkong`) VPC (`10.0.0.0/16`) and an AWS Singapore (`ap-southeast-1`) VPC (`172.16.0.0/16`) accessing each other's internal services.

VPClink deploys one gateway virtual machine in the selected subnet on each end (inside **your own cloud account**). The two gateways establish an encrypted tunnel over public addresses to carry private-network traffic, and automatically write "peer CIDR → local gateway" route entries into both route tables. No components need to be installed on business hosts.

## Prerequisites

- A VPC with available subnets on each end; the two CIDR ranges must not overlap (AWS VPCs commonly use `172.16.0.0/16` or `10.x.0.0/16` — keep it distinct from the Alibaba Cloud side).
- Cloud account authorization completed on both ends (see Step 1).
- A pingable EC2 instance reserved in the peer subnet for verification (you can also create the link first).
- **AWS subnets need IGW/NAT egress**: the platform assigns a public IP to the gateway at creation time, but the subnet route must be able to reach the internet.

## Step 1: Prepare cloud account credentials for both ends

### Alibaba Cloud side

VPClink currently supports Alibaba Cloud **International** accounts only. Create a RAM sub-account for VPClink (check OpenAPI access), grant the `AliyunVPCFullAccess` and `AliyunECSFullAccess` system policies, and save the AccessKey ID / AccessKey Secret.

### AWS side

Sign in to the AWS console → **IAM** → **Users** → **Create user**; for permissions choose Attach policies directly and grant `AmazonVPCFullAccess` and `AmazonEC2FullAccess`. After creation, open the user details → **Security credentials** → **Create access key** (choose the third-party service use case) and save the Access key ID and Secret access key.

> For detailed step-by-step instructions and least-privilege guidance, see [Cloud account credentials](credentials.md).

## Step 2: Create the private link

1. Sign in to the [vpclink.com](https://vpclink.com) console, go to **Cloud Accounts → Add Cloud Account**, and enter the credentials for both ends (for AWS, the Access key ID / Secret access key).
2. Go to **Private Links → Create Link**: for the source, select Alibaba Cloud Hong Kong (`ap-hongkong`) → VPC/subnets; for the destination, select AWS → `ap-southeast-1` → the VPC and subnets → Next.
3. **Confirm & Deploy**: for cross-region production environments, **High availability (dual gateway)** is recommended (a Pro-plan feature that requires an administrator to enable the entitlement; see [Dual-gateway HA networking](ha-network.md)). The AWS gateway spec can be picked under custom instance type (the list shows the specs available in that AWS region) → **Deploy (both ends in parallel)**; the link status becomes **Online** in 2-5 minutes.

## Step 3: Verify connectivity

From a host in the source subnet, `ping` the private IP of an EC2 instance in the AWS subnet. If it replies, the private networks are connected. The **Topology** view in the console shows both gateways, the encrypted tunnel and live packet loss.

## Notes

- **Cross-region latency and bandwidth**: link traffic is encrypted over the public internet; latency depends on the two regions and carrier routes — the closer the two regions, the better. Link bandwidth is determined by the public bandwidth of the gateways on both ends and can be adjusted via the custom instance type on the confirm page.
- AWS security groups allow outbound traffic by default, so usually no change is needed.
- Gateway VMs on both ends are billed by the respective cloud providers on a pay-as-you-go basis and are released together when the link is deleted.
- If routes conflict, follow the prompt to authorize the override; if the link is abnormal, check **Link Events** first.

## Further reading

- [Quick Start](quickstart.md)
- [Dual-gateway HA networking](ha-network.md)
- [FAQ](faq.md)

---

The VPClink Free plan includes 1 standard cross-cloud link. Sign up at [vpclink.com](https://vpclink.com) to try this scenario.
