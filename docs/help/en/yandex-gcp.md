# Yandex Cloud and Google Cloud Private Networking Guide

**Scenario**: private networking between a Yandex Cloud VPC and a Google Cloud VPC network. Typical topology: a Yandex Moscow (`ru-central1`) VPC and a GCP VPC (e.g. `europe-west1` Belgium, `asia-east1` Taiwan) accessing each other's internal services.

VPClink deploys one gateway virtual machine in the selected subnet on each end (inside **your own cloud account**). The two gateways establish an encrypted tunnel over public addresses to carry private-network traffic, and automatically write "peer CIDR → local gateway" route entries into both route tables. No components need to be installed on business hosts.

## Prerequisites

- **Yandex**: an available **folder** (the `folders/<...>` segment in any console resource URL is the folder_id).
- **GCP**: at least one project under the account; attach a Billing account before creating gateways.
- The two CIDR ranges must not overlap; reserve one pingable host in each peer subnet for verification.

## Step 1: Prepare cloud account credentials for both ends

### Yandex Cloud side (service account authorized key)

Yandex Cloud scopes authorization to a **folder**. Create a service account for the target folder and issue an authorized key; the recommended role binding is `vpc.admin` + `compute.admin` + `vpc.user`:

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

Save the authorized_key.json, go back to VPClink **Add Cloud Account → Yandex Cloud**, paste the full JSON and fill in the folder_id to finish authorization. See [Cloud account credentials](credentials.md) for detailed steps.

### Google Cloud side (one-click authorization via Cloud Shell)

Open Google **Cloud Shell**, and in the VPClink **Add Cloud Account → Google Cloud** dialog click **Copy authorization command** and run it — it automatically creates a service account, grants `compute.networkAdmin` and exports a key JSON; paste the entire JSON file content back into VPClink to finish authorization.

## Step 2: Create the private link

1. Sign in to the [vpclink.com](https://vpclink.com) console; after entering both cloud accounts, go to **Private Links → Create Link**.
2. For the source, select the Yandex Cloud account → target folder → region (e.g. `ru-central1`) → cloud / VPC and subnets; for the destination, select the GCP account → region → the VPC network and subnets.
3. **Confirm & Deploy**: both **Standard (single gateway)** and **High availability (dual gateway)** are supported (HA is a Pro-plan feature that requires an administrator to enable the entitlement; see [Dual-gateway HA networking](ha-network.md)). Gateway specs can be customized; leave empty for platform defaults → **Deploy (both ends in parallel)**; the link status becomes **Online** in 2-5 minutes.

## Step 3: Verify connectivity

From a Yandex virtual machine, `ping` the private IP of a host in the peer subnet. If it replies, the private networks are connected. The **Topology** view in the console shows both gateways, the encrypted tunnel and live packet loss.

## Notes

- Yandex resources are isolated per folder and authorization is scoped to a folder; **the subnet and the gateway must be in the same region**.
- GCP networks deny inbound ICMP by default; before verifying, allow ICMP and business ports from the gateway subnet / peer CIDR.
- Gateway VMs on both ends are billed by the respective cloud providers on a pay-as-you-go basis and are released together when the link is deleted.
- If the link status is abnormal, check the **Link Events** list first.

## Further reading

- [Quick Start](quickstart.md)
- [OVH Cloud to Google Cloud private networking](ovh-gcp.md)
- [Dual-gateway HA networking](ha-network.md)
- [FAQ](faq.md)

---

The VPClink Free plan includes 1 standard cross-cloud link. Sign up at [vpclink.com](https://vpclink.com) to try this scenario.
