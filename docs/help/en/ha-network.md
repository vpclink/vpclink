# Dual-Gateway (HA) Networking Guide

**Scenario**: production environments require cross-cloud / same-cloud private links with **gateway-level fault tolerance** — a single gateway VM failure must not affect private networking.

In standard mode, one gateway is deployed on each end of the link, so a gateway VM failure interrupts the link. **High-availability mode** deploys a primary/backup pair of gateways on each end (four in total), serving traffic through an **HA IP**:

- In your route tables, the next hop of the "peer CIDR" routes points to the **HA IP** (written automatically by the platform).
- When the primary gateway fails, the backup gateway **takes over** the HA IP automatically — the IP stays unchanged, no route changes are needed, and business traffic recovers automatically.
- The link carries a **High availability (dual gateway)** badge in the link list; click **Primary/Backup Details** to view each gateway's online status and role (primary · carrying traffic / backup · hot standby).

## Prerequisites

- High availability is a **Pro Plan** exclusive feature and requires an administrator to enable the **dual-gateway (HA) entitlement** in the backend (not granted by default — contact support; the Standard plan includes 4 cross-cloud single-node links without HA).
- The two CIDR ranges must not overlap, and subnets need enough addresses: reserve 2 private IPs + 2 public IPs per end (1+1 in standard mode).
- Confirm on the **Subscription** page that the quota is sufficient (single-gateway and dual-gateway links have separate quota pools, each link taking 1).

## Steps

1. Sign in to the [vpclink.com](https://vpclink.com) console and create a link following [Quick Start](quickstart.md); at step 3 **Confirm & Deploy**, choose **High availability (dual gateway)** as the **run mode**.
2. Everything else stays the same; the platform deploys primary/backup gateways on both ends in parallel (four gateway VMs in total, billed by the VMs actually created).
3. After deployment, open the HA details page and confirm the **HA IP** is assigned and both gateways are online.
4. Verify connectivity per the scenario guides (`ping` the peer private IP + test business ports).

## Primary/backup switchover

- **Automatic takeover**: when the primary gateway fails (e.g. the VM goes down), the backup gateway takes over the HA IP automatically — no manual intervention needed.
- **Manual switchover**: to swap the primary/backup roles (e.g. for a canary host replacement), click **Primary/Backup Switchover** in the HA panel; traffic flows through the HA IP and the interruption is expected to last a few seconds.

## Production environment checklist

- [ ] The two CIDR ranges do not overlap and subnets have enough addresses (2 private IPs + 2 public IPs per end).
- [ ] The run mode is set to **High availability (dual gateway)**.
- [ ] Gateway specs and public bandwidth are sized for peak business load (custom instance type available on the confirm page).
- [ ] Connectivity is verified with `ping` and business ports after the link is created.
- [ ] **Pro Plan** is subscribed and the administrator has enabled the dual-gateway entitlement.

## Further reading

- [Quick Start](quickstart.md)
- [Alibaba Cloud to Tencent Cloud private networking](aliyun-tencent.md)
- [FAQ](faq.md)

---

The VPClink Free plan includes 1 standard cross-cloud link; dual-gateway HA is a Pro-plan feature. Sign up at [vpclink.com](https://vpclink.com) to try it, or contact support to get it enabled.
