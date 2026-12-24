# OVH Cloud and Google Cloud Private Networking Guide

**Scenario**: private networking between an OVH Cloud Private Network and a Google Cloud VPC network. Typical topology: an OVH Private Network in a mainstream European region (`GRA11` Roubaix / `SBG5` Strasbourg) and a GCP VPC (e.g. `asia-east1`, `europe-west1`) accessing each other's internal services.

VPClink deploys one gateway virtual machine in the selected subnet on each end (inside **your own cloud account**). The two gateways establish an encrypted tunnel over public addresses to carry private-network traffic, and automatically write routes on both ends. No components need to be installed on business hosts.

## Prerequisites

- **OVH**: an existing Public Cloud project (Service Name, e.g. `pn-xxxxxx`), and **vRack already associated with the project** (an OVH private network must live inside a vRack — otherwise instance creation fails with a `Network ... not reachable` 400).
- **GCP**: at least one project under the account; attach a Billing account before creating gateways.
- The two CIDR ranges must not overlap; reserve one pingable host in each peer subnet for verification.

## Step 1: Prepare cloud account credentials for both ends

### OVH Cloud side (API key triple)

1. Confirm which site the account belongs to (check the sign-in portal domain: Europe `www.ovhcloud.com` / International `us.ovhcloud.com` / Canada `www.ovh.com/ca/en`) — OVH operates its sites independently and resources are not shared across them.
2. On that site's createToken page (Europe: `https://eu.api.ovh.com/createToken/`), generate an **Application Key / Application Secret / Consumer Key**. Rights must include, line by line, `/me`, `/cloud/project`, `/cloud/project/*` (GET/POST/PUT/DELETE) and `/vrack`, `/vrack/*/cloudProject` — 8 entries in total.
3. If vRack is not yet enabled: console → Bare Metal Cloud → vRack (free order) → Associate a service → select your Public Cloud project.

> For the purpose of each of the 8 rights entries, see [Cloud account credentials](credentials.md). Select the site the account belongs to when authorizing; if you pick the wrong one, the platform retries other sites and corrects it automatically.

### Google Cloud side (one-click authorization via Cloud Shell)

Open Google **Cloud Shell**, and in the VPClink **Add Cloud Account → Google Cloud** dialog click **Copy authorization command** and run it — it automatically creates a service account, grants `compute.networkAdmin` and exports a key JSON; paste the entire JSON file content back into VPClink to finish authorization.

## Step 2: Create the private link

1. Sign in to the [vpclink.com](https://vpclink.com) console; after entering both cloud accounts, go to **Private Links → Create Link**.
2. For the source, select the OVH Cloud account → region (e.g. `GRA11` / `SBG5`) → the Private Network and subnets under the Public Cloud project; for the destination, select the GCP account → region → the VPC network and subnets.
3. **Confirm & Deploy**: both **Standard (single gateway)** and **High availability (dual gateway)** are supported (HA is a Pro-plan feature that requires an administrator to enable the entitlement; see [Dual-gateway HA networking](ha-network.md)). Gateway specs can be customized; leave empty for platform defaults → **Deploy (both ends in parallel)**; the link status becomes **Online** in 2-5 minutes.

## Step 3: Verify connectivity

From an OVH instance, `ping` the private IP of a host in the peer subnet. If it replies, the private networks are connected. The **Topology** view in the console shows both gateways, the encrypted tunnel and live packet loss.

## Notes

- An OVH Private Network is scoped to a region; make sure the selected network is in the target region.
- GCP networks deny inbound ICMP by default; before verifying, allow ICMP and business ports from the gateway subnet / peer CIDR.
- OVH / GCP gateway VMs are billed by the respective cloud providers on a pay-as-you-go basis, independent of the VPClink subscription; they are released together when the link is deleted.
- If the link status is abnormal, check the **Link Events** list first.

## Further reading

- [Quick Start](quickstart.md)
- [Yandex Cloud to Google Cloud private networking](yandex-gcp.md)
- [Dual-gateway HA networking](ha-network.md)
- [FAQ](faq.md)

---

The VPClink Free plan includes 1 standard cross-cloud link. Sign up at [vpclink.com](https://vpclink.com) to try this scenario.
