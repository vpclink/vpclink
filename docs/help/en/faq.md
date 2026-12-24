# FAQ

## Billing

**Q: How is VPClink priced?**

Every new account starts on the **Free plan** automatically: 1 cross-cloud single-node link (single gateway), free to use. Upgrade plans when you need more links: **Standard plan** (4 cross-cloud single-node links + network algorithm acceleration; price shown at purchase time), **Pro plan** (more links + dedicated-line acceleration — contact us for dual-node HA links). Monthly / quarterly / semi-annual / annual billing supported, multiple months roll over automatically. See the **Subscription** page in the console or the pricing page for details.

**Q: Who pays for the gateway VMs?**

Gateway VMs, public IPs and traffic are created **inside your own cloud account** and billed by the cloud provider, independent of the VPClink subscription. Specs (instance type / disk / public bandwidth) are chosen on the link confirm page (empty = platform defaults); costs follow the provider's pricing.

**Q: Do deleted links leave provider charges behind?**

No. Deleting a link releases the platform-created gateway VMs and public IPs. If you supplied your own VM when creating the link, only the platform's link configuration is removed and the VM is kept.

**Q: What are the Free plan limits?**

The Free plan includes **1 cross-cloud single-node link (single gateway)**, free to use with no expiry. **Dual-gateway high availability is a Pro-plan feature** — the dual-gateway option is greyed out when creating a link. The Standard plan includes **4 cross-cloud single-node links + network algorithm acceleration** (no HA); the Pro plan offers **more links + dedicated-line acceleration, and dual-node HA links — contact us**. Quotas are shown on the **Subscription** page.

## Security & permissions

**Q: How do you use my AK/SK?**

Only to create and maintain link resources (gateway VMs, security groups, route entries) inside your own account; stored encrypted. Use a dedicated sub-account with only VPC/ECS/security-group permissions — revocation in your cloud console stops the platform from operating that cloud at any time.

**Q: Is the link traffic encrypted?**

Yes. The two gateways talk to each other through an encrypted public-internet tunnel; traffic is encrypted end-to-end across the internet — neither the cloud providers nor intermediate networks can read it.

**Q: Will you touch my route tables?**

The platform only writes the routes a link needs (destination = peer CIDR, next hop = local gateway). On conflict it asks first (**Authorize Override**) or waits for you to clean up manually — it never deletes your routes on its own.

## Usage & troubleshooting

**Q: Which providers are supported?**

Alibaba Cloud, Tencent Cloud, Huawei Cloud, Volcengine, AWS, Azure, Google Cloud, OVH Cloud and Yandex Cloud (same-cloud cross-VPC networking included).

**Q: Can one VPC join multiple links?**

Yes. A VPC can hold several links at once — e.g. one to Tencent Cloud and one to AWS — forming a star multi-cloud network.

**Q: Can source and destination be the same VPC?**

No — hosts inside one VPC already communicate. Different VPCs under the same account can be connected; see [same-cloud cross-VPC networking](samecloud-vpc.md).

**Q: What if deployment fails?**

Open **Operation Log** (top-right) for per-stage timing and failure reasons. The most common are route conflicts (choose Authorize Override or fix manually, then **Retry**) and provider quota limits (raise the quota, then retry).

**Q: The link shows "Online" but my traffic doesn't flow.**

Check in order: ① the peer host exists and is running; ② the peer security group/firewall allows your CIDR on ICMP/business ports; ③ neither subnet overlaps a third-party VPN/dedicated-line range. If it still fails, check **Link Events** and topology packet loss, then report the symptoms and events to the [community](https://github.com/vpclink/vpclink/discussions).

**Q: What happens if a gateway goes offline?**

Single mode: the link is down while the gateway is offline and rebuilds automatically after recovery. Dual mode: the backup takes over the HA IP and business usually continues unaffected.

**Q: Can I unbind or replace a cloud account?**

An account used by running links cannot be unbound directly; to rotate keys, click **Update Credentials** on the Cloud Accounts page — no need to rebuild links.

## More help

- [Quick Start](quickstart.md)
- [Cloud Account Credentials](credentials.md)
- Community & feedback: [GitHub Discussions](https://github.com/vpclink/vpclink/discussions)
