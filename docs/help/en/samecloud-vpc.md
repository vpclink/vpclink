# Same-Cloud Cross-VPC Private Networking Guide

**Scenario**: two VPCs in the same cloud need private networking without using the cloud's native peering / enterprise network features. Typical topology: an Alibaba Cloud Hong Kong `Production VPC` (10.0.0.0/16) and `Office VPC` (10.2.0.0/16).

VPClink deploys one gateway virtual machine in the selected subnet on each end (inside **your own cloud account**). The two gateways establish an encrypted tunnel over public addresses to carry private-network traffic, and automatically write "peer CIDR → local gateway" route entries into both VPC route tables. No components need to be installed on business hosts.

## Prerequisites

- The cloud account is already authorized (see [Cloud account credentials](credentials.md)).
- The two VPC CIDR ranges do not overlap.
- One pingable host reserved in each subnet for verification (you can also create the link first).

## Steps

1. Sign in to the [vpclink.com](https://vpclink.com) console and go to **Private Links → Create Link**.
2. Select **the same cloud account** for both source and destination, and pick two different VPCs and their subnets.
3. **Confirm & Deploy**: choose the run mode — **Standard (single gateway)** or **High availability (dual gateway)** (a Pro-plan feature that requires an administrator to enable the entitlement; see [Dual-gateway HA networking](ha-network.md)) → **Deploy (both ends in parallel)**; the link status becomes **Online** in 2-5 minutes.
4. Verify: from a host in the source VPC, `ping` the private IP of a host in the peer VPC.

> Note: source and destination cannot be the same VPC (hosts inside one VPC are already connected). If both ends end up with the same VPC during selection, the page prompts you to change it.

## Notes

- Gateway VMs are billed by the cloud provider on a pay-as-you-go basis and are released together when the link is deleted.
- If routes conflict, follow the prompt to authorize the override; if the link is abnormal, check **Link Events** first.

## Further reading

- [Quick Start](quickstart.md)
- [Dual-gateway HA networking](ha-network.md)
- [FAQ](faq.md)

---

The VPClink Free plan includes 1 standard cross-cloud link. Sign up at [vpclink.com](https://vpclink.com) to try this scenario.
