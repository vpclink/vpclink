# 云账号授权准备：各云厂商授权指南

VPClink 通过你提供的云账号凭据，在**你自己的云账号**内创建和维护链路所需的网关资源（网关虚拟机、安全组、路由表项）。因此每个需要参与组网的云，都需要完成一次授权。本指南教你为你使用的云厂商准备最小权限的专用凭据。

> 最佳实践：为 VPClink 单独创建一个云子账号，只授予 VPC 与虚拟机相关权限，不使用主账号 AK/SK。授权随时可在云控制台撤销，撤销后平台将无法再操作该云上的资源。

## 阿里云（RAM 子账号）

> **站点说明**：VPClink 当前仅支持阿里云**国际站**账号，国内站暂不开放。国际站控制台入口为 console.alibabacloud.com（RAM 为 ram.console.alibabacloud.com）。

1. 登录阿里云**国际站**控制台，进入 **RAM 访问控制台**（RAM Users）。
2. 点击 **创建用户**，勾选 **OpenAPI 调用访问**，自动生成 AccessKey。
3. 回到用户列表，对该用户点击 **添加权限**，授予：
   - `AliyunVPCFullAccess`（专有网络 VPC）
   - `AliyunECSFullAccess`（云服务器与安全组）
4. 保存生成的 **AccessKey ID** 与 **AccessKey Secret**（Secret 仅显示一次）。凭据直接可用于 VPClink（国际站与国内站共用同一套 OpenAPI 域名），地域下拉会自动列出国际站开通的地域。

## 腾讯云（CAM 子用户）

> **站点说明**：VPClink 当前仅支持腾讯云**国际站**账号，国内站暂不开放。国际站控制台入口为 console.tencentcloud.com。

1. 登录腾讯云**国际站**控制台，进入 **访问管理 CAM** → **用户** → **新建用户** → **自定义创建**。
2. 用户类型选择 **子用户**，访问方式勾选 **编程访问**（自动生成 SecretId/SecretKey）。
3. 权限选择直接关联策略，授予：
   - `QcloudVPCFullAccess`（私有网络）
   - `QcloudCVMFullAccess`（云服务器与安全组）
4. 保存生成的 **SecretId**（即 AccessKey ID）与 **SecretKey**（即 AccessKey Secret）。凭据直接可用于 VPClink（国际站与国内站共用同一套 API 域名与地域 ID 体系），地域下拉会自动列出国际站开通的地域（东京、首尔等）。

## 华为云（IAM 子用户）

> **站点说明**：VPClink 当前仅支持华为云**国际站**账号，国内站暂不开放。国际站入口见 www.huaweicloud.com/intl，以国际站账号登录控制台。

1. 登录华为云**国际站**控制台，进入 **统一身份认证服务 IAM** → **用户** → **创建用户**。
2. 访问方式勾选 **编程访问**，创建后在该用户的 **安全设置** 中 **新增访问密钥**，下载凭证文件。
3. 回到用户页点击 **授权**，授予：
   - `VPC FullAccess`（虚拟私有云）
   - `ECS FullAccess`（弹性云服务器与安全组）
4. 凭证文件中的 **Access Key Id** 与 **Secret Access Key** 即为所需的 AK/SK。凭据直接可用于 VPClink（API 域名体系一致），地域下拉会自动列出账号开通的地域。

## 火山引擎（IAM 子用户）

> **站点说明**：火山引擎为国内站账号，控制台入口为 console.volcengine.com。VPClink 当前支持火山引擎大陆地域。

1. 登录火山引擎控制台，进入 **访问控制（IAM）** → **用户** → **创建用户**。
2. 访问方式勾选 **编程访问**，创建完成后在该用户的 **API 访问密钥** 中 **新建 Access Key**，下载凭证文件（Secret 仅显示一次）。
3. 回到用户列表，对该用户点击 **授权**，授予系统策略：
   - `VPCFullAccess`（专有网络 VPC/子网/路由表/安全组）
   - `ECSFullAccess`（云服务器实例/镜像/云助手）
4. 凭证文件中的 **Access Key ID** 与 **Secret Access Key** 即为所需的 AK/SK。凭据直接可用于 VPClink，地域下拉会自动列出账号开通的地域。

> **云助手一次性开通**：火山引擎新账号首次使用前，需在 ECS 控制台进入 **云助手** 页面按提示开通（账号级一次性操作）。平台建站后会经云助手向网关下发运维命令，未开通会导致建站后的巡检命令无法执行。

## AWS（IAM 用户）

1. 登录 AWS 控制台，进入 **IAM** → **Users** → **Create user**。
2. 权限选择 **Attach policies directly**，授予：
   - `AmazonVPCFullAccess`（VPC 与路由）
   - `AmazonEC2FullAccess`（EC2 与安全组）
3. 创建完成后进入用户详情 → **Security credentials** → **Create access key**，选择第三方服务场景。
4. 保存 **Access key ID** 与 **Secret access key**。

## Azure（Cloud Shell 一键授权）

> 前置条件：当前账号需有可用的 Azure 订阅。个人 outlook 账号默认没有订阅，需先在 portal.azure.com 注册订阅并绑卡。

1. 打开 Azure **Cloud Shell**（Bash）。
2. 在 VPClink **添加云账号** 界面选择 **Azure**，点击 **复制授权命令**，把命令粘贴到 Cloud Shell 执行——它会自动创建服务主体并授予订阅 Contributor 角色。
3. 复制命令输出的 JSON，粘贴回 VPClink 的粘贴框，平台自动填充 Tenant ID、Subscription ID、Client ID、Client Secret 四项。
4. 点击 **创建并授权** 完成。

> Cloud Shell 打不开？可在本地安装 Azure CLI（`winget install -e --id Microsoft.AzureCLI`）→ `az login` → 执行同一命令，效果相同。

## Google Cloud（Cloud Shell 一键授权）

> 前置条件：账号下至少有一个 GCP 项目；正式建站前需在控制台给项目绑定 Billing 账单账户（命令会自动启用 Compute API）。

1. 打开 Google **Cloud Shell**。
2. 在 VPClink **添加云账号** 界面选择 **Google Cloud**，点击 **复制授权命令**，粘贴到 Cloud Shell 执行——它会自动创建服务账号、授予最小角色 `compute.networkAdmin` 并导出密钥 JSON。
3. 用编辑器打开输出的密钥 JSON 文件，把**整个文件内容**粘贴回 VPClink 的粘贴框，平台自动填充服务账号邮箱、私钥与项目 ID。
4. 点击 **创建并授权** 完成。

> Cloud Shell 打不开？可在本地安装 gcloud CLI → `gcloud auth login` → 执行同一命令，效果相同。

## OVHcloud（API 三件套）

> OVHcloud 按 **欧洲站 / 国际站（美国）/ 加拿大站** 分站点运营，账号与资源互不互通。请先确认账号是在哪个站点注册的（看登录门户域名：`www.ovhcloud.com` / `us.ovhcloud.com` / `www.ovh.com/ca/en`——加拿大站 OVHcloud Canada，法语入口 `www.ovh.com/ca/fr`），再到对应站点生成凭据。

1. 登录对应站点的 OVHcloud 控制台，进入 **Public Cloud**，确认账号下已有云项目（Service Name，形如 `pn-xxxxxx`）。
2. 打开对应站点的 API 令牌创建页：
   - 欧洲站：`https://eu.api.ovh.com/createToken/`
   - 加拿大站：`https://ca.api.ovh.com/createToken/`
   - 国际站：`https://api.us.ovhcloud.com/createToken/`
3. 填写令牌信息：
   - Application name：任意，例如 `vpclink`
   - Application description：可留空
   - Validity：按需选择（例如 unlimited）
   - Rights：按「方法 + 路径」逐条添加以下 **8 条**（缺一条对应操作就会失败）：

     | # | 方法 | 路径 | 用途 |
     |---|------|------|------|
     | 1 | GET | `/me` | 添加账号时校验凭据与账号身份 |
     | 2 | GET | `/cloud/project` | 枚举账号下的云项目（多项目时供选择） |
     | 3 | GET | `/cloud/project/*` | 读取规格/镜像/私网/实例等（建站前置与巡检） |
     | 4 | POST | `/cloud/project/*` | 创建网关实例/私网，签发 Neutron 访问令牌 |
     | 5 | PUT | `/cloud/project/*` | 下发子网路由（host_routes） |
     | 6 | DELETE | `/cloud/project/*` | 删除站点时清理实例/私网/平台用户 |
     | 7 | GET | `/vrack` | 建站预检：读取账号下 vRack 服务清单 |
     | 8 | GET | `/vrack/*/cloudProject` | 建站预检：校验 vRack 已关联你的云项目 |

     > `/me` 只需 GET，不要勾选其余方法。

     > **第 7–8 条为什么需要**：OVH 私网必须建在 vRack 内且 vRack 已关联云项目，网关实例才能挂私网（未关联时建站会被 OVH 拒绝并报 `Network ... not reachable` 类 400）。缺这两条授权时平台无法前置校验，仍可建站——但向导不会灰化不可用私网，建站失败只能事后看报错。若账号还没开通 vRack：控制台 → Bare Metal Cloud → vRack（免费下单）→ 进入详情页 → Associate a service → 选择你的 Public Cloud 项目。

   - 可选收紧：若该账号只服务一个固定云项目，可把第 2–6 条的 `/cloud/project/*` 替换为 `/cloud/project/<你的项目ID>/*`，权限即限定在该项目内（项目删除重建后 Service Name 会变，需重新生成令牌）。
4. 提交后页面会给出三件套：**Application Key（AK）**、**Application Secret（SK）**、**Consumer Key（CK）**。
5. 回到 VPClink **添加云账号** → 选择 **OVHcloud**，填入三件套并选择账号所属站点（欧洲站 / 国际站 / 加拿大站），点击 **创建并授权**。站点选错时平台会自动换站重试并纠正。

> Consumer Key 与创建时勾选的权限绑定；若在 OVH 控制台吊销了令牌，需要重新生成三件套并重新授权。

## Yandex Cloud（服务账号 authorized key）

> Yandex Cloud 以 **目录（folder）** 为资源容器，授权按目录生效。组织账号请让管理员为目标目录开放权限；个人账号默认拥有自己云下的全部目录。

1. 登录 Yandex Cloud 控制台，确认已有可用的 **目录（folder）**（控制台任意资源页 URL 中 `folders/<...>` 一段即 folder_id，记下来）。
2. 创建服务账号（推荐用控制台 AI 助手：让它「创建一个具备 `vpc.admin`、`compute.admin`、`vpc.user` 三个角色的服务账号，并为其签发 authorized key」），或走 **Yandex CLI**：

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

3. 保存生成的 **authorized_key.json**（含 `id` / `service_account_id` / `private_key` 三要素）。
4. 回到 VPClink **添加云账号** → 选择 **Yandex Cloud**，把 authorized_key.json 全文粘贴到引导框（自动提取），再填入 folder_id，点击 **创建并授权**。

> 授权校验会以该服务账号身份列举目录内网络；若提示权限不足，检查三个角色是否都绑定在目标目录上。密钥吊销后需重新签发 authorized key 并重新授权。

## 授权完成后

回到 VPClink **云账号** 页面，各账号状态显示 **已授权** 即可参与组网。接下来看[快速上手](quickstart.md)创建你的第一条链路。
