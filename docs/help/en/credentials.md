# Cloud Account Credentials: Guide for Six Providers

VPClink uses the credentials you provide to create and maintain link resources (gateway VMs, security groups, route entries) **inside your own cloud account**. Every cloud you want to network needs one authorization. This guide shows how to prepare least-privilege dedicated credentials for each of the six providers.

> Best practice: create a dedicated sub-account for VPClink with only VPC and VM permissions — never use root-account AK/SK. Authorization can be revoked any time in your cloud console; after revocation the platform stops operating resources in that cloud.

## Alibaba Cloud (RAM sub-account)

1. Open the **RAM console** in the Alibaba Cloud console.
2. Click **Create User**, check **OpenAPI Access** to auto-generate an AccessKey.
3. Back in the user list, click **Add Permission** and grant:
   - `AliyunVPCFullAccess` (VPC)
   - `AliyunECSFullAccess` (ECS and security groups)
4. Save the generated **AccessKey ID** and **AccessKey Secret** (the secret is shown only once).

## Tencent Cloud (CAM sub-user)

1. Open **Access Management (CAM)** → **Users** → **Create User** → **Custom Creation**.
2. Choose **Sub-user**, and for access method check **Programmatic Access** (auto-generates SecretId/SecretKey).
3. Attach policies directly:
   - `QcloudVPCFullAccess` (VPC)
   - `QcloudCVMFullAccess` (CVM and security groups)
4. Save the generated **SecretId** (used as AccessKey ID) and **SecretKey** (used as AccessKey Secret).

## Huawei Cloud (IAM sub-user)

1. Open **Identity and Access Management (IAM)** → **Users** → **Create User**.
2. Check **Programmatic access**; after creation, add an **Access Key** under the user's **Security Settings** and download the credentials file.
3. Back on the user page, click **Authorize** and grant:
   - `VPC FullAccess`
   - `ECS FullAccess`
4. The **Access Key Id** and **Secret Access Key** in the file are the AK/SK you need.

## Volcengine (IAM sub-user)

> **Region note**: Volcengine runs a mainland-China console only (console.volcengine.com). VPClink currently supports Volcengine mainland regions.

1. Sign in to the Volcengine console, open **Access Control (IAM)** → **Users** → **Create User**.
2. Check **Programmatic access**; after creation, create a new **Access Key** under the user's **API access keys** and download the credentials file (the secret is shown only once).
3. Back on the user list, click **Authorize** and grant the built-in policies:
   - `VPCFullAccess` (VPC, subnets, route tables, security groups)
   - `ECSFullAccess` (instances, images, Cloud Assistant)
4. The **Access Key ID** and **Secret Access Key** in the file are the AK/SK you need. Credentials work with VPClink directly; the region dropdown lists all regions enabled for your account.

> **One-time Cloud Assistant activation**: a new Volcengine account must enable **Cloud Assistant** in the ECS console before first use (account-level, one-time). The platform runs gateway maintenance commands through Cloud Assistant after site creation — without it, post-install diagnostics cannot run.

## AWS (IAM user)

1. Open **IAM** → **Users** → **Create user**.
2. Choose **Attach policies directly** and grant:
   - `AmazonVPCFullAccess` (VPC and routing)
   - `AmazonEC2FullAccess` (EC2 and security groups)
3. After creation, open the user → **Security credentials** → **Create access key** (choose the third-party service use case).
4. Save the **Access key ID** and **Secret access key**.

## Azure (one-click via Cloud Shell)

> Prerequisite: an active Azure subscription. Personal outlook accounts have none by default — register a subscription and attach a card at portal.azure.com first.

1. Open Azure **Cloud Shell** (Bash).
2. In the VPClink **Add Cloud Account** dialog choose **Azure**, click **Copy authorization command**, and run it in Cloud Shell — it creates the service principal and grants the subscription Contributor role.
3. Paste the command's JSON output back into VPClink; the platform auto-fills Tenant ID, Subscription ID, Client ID and Client Secret.
4. Click **Create & Authorize**.

> Cloud Shell unavailable? Install Azure CLI locally (`winget install -e --id Microsoft.AzureCLI`) → `az login` → run the same command — identical result.

## Google Cloud (one-click via Cloud Shell)

> Prerequisite: at least one project under your account; bind a Billing account before creating gateways (the command enables the Compute API automatically).

1. Open Google **Cloud Shell**.
2. In the VPClink **Add Cloud Account** dialog choose **Google Cloud**, click **Copy authorization command**, and run it in Cloud Shell — it creates a service account, grants the minimal role `compute.networkAdmin`, and exports a key JSON.
3. Open the exported key JSON and paste the **entire file content** back into VPClink; the platform auto-fills the service-account email, private key and project ID.
4. Click **Create & Authorize**.

> Cloud Shell unavailable? Install gcloud CLI → `gcloud auth login` → run the same command — identical result.

## OVHcloud (API key triple)

> OVHcloud runs separate **Europe / International (US) / Canada** sites — accounts and resources are not shared across sites. Confirm which site your account belongs to (check your sign-in portal: `www.ovhcloud.com` / `us.ovhcloud.com` / `www.ovh.com/ca/en` — OVHcloud Canada; French: `www.ovh.com/ca/fr`), then create the credentials on that site.

1. Sign in to the OVHcloud console for your site, open **Public Cloud**, and make sure your account has a cloud project (Service Name, e.g. `pn-xxxxxx`).
2. Open the API token page for that site:
   - Europe: `https://eu.api.ovh.com/createToken/`
   - Canada: `https://ca.api.ovh.com/createToken/`
   - International: `https://api.us.ovhcloud.com/createToken/`
3. Fill in the token form:
   - Application name: anything, e.g. `vpclink`
   - Application description: optional
   - Validity: as needed (e.g. unlimited)
   - Rights: at least `GET /me` and GET/POST/PUT/DELETE on `/cloud/*`, plus `GET /vrack` and `GET /vrack/*/cloudProject` (build-site precheck: an OVH private network must live in a vRack that is associated with your Public Cloud project, otherwise instance creation fails with a `Network ... not reachable` 400). If vRack is not yet enabled: console → Bare Metal Cloud → vRack (free) → open its page → Associate a service → pick your Public Cloud project.
4. Submitting returns the triple: **Application Key (AK)**, **Application Secret (SK)**, **Consumer Key (CK)**.
5. Back in VPClink **Add Cloud Account** → choose **OVHcloud**, fill in the triple and pick your account's site (Europe / International / Canada), then **Create & Authorize**. If you pick the wrong site, the platform retries the other sites and corrects it automatically.

> The Consumer Key is bound to the rights selected at creation; if you revoke the token in the OVH console, generate a new triple and re-authorize.

## Yandex Cloud (service account authorized key)

> Yandex Cloud organizes resources under **folders**, and authorization is scoped to a folder. Organization accounts: ask your admin to grant access to the target folder; personal accounts have full access to their own cloud by default.

1. Sign in to the Yandex Cloud console and pick a **folder** (the `folders/<...>` segment in any console resource URL is the folder_id — save it).
2. Create a service account and issue an authorized key. Easiest: ask the console AI assistant to "create a service account with `vpc.admin`, `compute.admin` and `vpc.user` roles and issue an authorized key for it", or use the **Yandex CLI**:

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

3. Save the generated **authorized_key.json** (contains `id` / `service_account_id` / `private_key`).
4. Back in VPClink **Add Cloud Account** → choose **Yandex Cloud**, paste the full authorized_key.json (auto-extracted), fill in folder_id, then **Create & Authorize**.

> Credential verification lists networks in the folder as the service account; if you get a permission error, check that all three roles are bound to the target folder. If the key is revoked, issue a new authorized key and re-authorize.

## After authorization

Back on the VPClink **Cloud Accounts** page, every account should show **Authorized** and is ready for networking. Next: the [Quick Start](quickstart.md) to create your first link.
