# 使用 CodeArts 从零完成 FastCRM 的构建与交付

> 语言：**简体中文** ｜ [English](README.md)

> [中文版演示文稿](https://huaweiaislides.qwadada.workers.dev/ppts/fastcrm/inspire?lang=zh#slide=1) ｜ [English slides](https://huaweiaislides.qwadada.workers.dev/ppts/fastcrm/inspire?lang=en#slide=1)

## 这个 Demo 要展示什么

- **从分段交接到一条工作流**：同一个需求「深浅色主题切换」，过去由五个角色各自操作工具、逐环节交接核对；现在由 CodeArts Agent 串起同一条 [`/req-flow`](./req-flow/SKILL.md)。
- **五个角色沿用同一需求编号**：产品经理、SE、开发、测试、运维在同一个需求编号下工作，交接不再靠口头转述，进度和结果按需求统一追踪。
- **码道调用工具，人工把关**：写需求、拆任务、写代码、过检查、上线五步由码道调用 CodeArts Req、Repo、TestPlan、Check 和 Pipeline 完成，人只做确认与审核。页面标注的全流程提效目标是 50%+。 [中文版演示文稿](https://huaweiaislides.qwadada.workers.dev/ppts/fastcrm/inspire?lang=zh#slide=1) ｜ [English slides](https://huaweiaislides.qwadada.workers.dev/ppts/fastcrm/inspire?lang=en#slide=1)

![CodeArts Agent 通过 /req-flow 串联五个角色，共用一个需求编号，从写需求到发布上线。](./images/00-what-this-demo-shows.png)

![FastCRM 交付与运行架构。CodeArts Req 中的 Story 拆为 Task，Task 关联 CodeArts Repo 中的 MR。流水线检查代码、构建镜像并部署到 CCE。浏览器经 ELB 和 EIP 访问，应用经公网 NAT 调用模型 API。](./images/00-fastcrm-architecture.png)

以 FastCRM 为例，先在本地运行应用，把代码导入 CodeArts Repo，手动构建镜像并部署到 CCE。基线验证后，再用 CodeArts Agent 创建「深浅色主题切换」需求、开发并提交合并请求，通过流水线交付更新。

五个角色使用的 `/req-flow` Skill 物料见 [req-flow/SKILL.md](./req-flow/SKILL.md)。用同一条 `/req-flow` 交付「Telegram 任务通知」需求的完整记录，见 [FastCRM 的 Telegram 任务通知｜`/req-flow` 从需求到上线](./telegram/README.zh-CN.md)。

云上资源统一使用**亚太-新加坡（AP-Singapore，`ap-southeast-3`）**。项目、代码仓和工作负载在演示中都叫 `fastcrm-base`，代码仓的默认分支为 `main`。复现时将项目 ID、SSH 地址、镜像组织和公网 IP 换成自己的资源值。

## 1. 准备 CodeArts 环境

### 1.1 安装 IDE 并开通套餐

1. 安装 **CodeArts Agent IDE**，准备 Git 和 Python。本地启动命令以 Windows PowerShell 为例，构建镜像使用 Python 3.12。
2. 登录华为云国际站，在**亚太-新加坡**开通 CodeArts 套餐。演示使用 **CodeArts Combo → CodeArts Basic**，共 **5 个席位**。在 **CodeArts → Resources** 确认资源状态为 **Normal**，点击 **Go to Workspace** 进入工作区。

   ![CodeArts 资源页中的 Basic 套餐和 5 个席位](./images/01-codearts-resource.png)

### 1.2 安装 CodeArts DevOps 工具链和 KooCLI

CodeArts DevOps 资源包包含 CodeArts 专用的 Agent、Skill 和 **KooCLI（`hcloud`）**。IDE 通过这些 Agent 和 Skill 调用 `hcloud`，再由它访问云上的 CodeArts API。后续在会话里查询代码仓、读取或创建 Req 工作项、操作流水线，都需要先接通这条链路。

1. 在 CodeArts Agent IDE 中打开一个空工作区。按国际站指南的 **Preparations** 下载并解压 CodeArts DevOps 资源包，在解压目录运行 `install.bat`。走中文版的 IDE 安装流程时，按「准备工作」先安装 `codearts-devops-install` Skill，再发送提示词 `安装CodeArts DevOps插件`。[国际站安装指南](https://support.huaweicloud.com/intl/en-us/bestpractice-codeartsagent/codeartsagent_bp_0053.html) · [中文版安装指南](https://support.huaweicloud.com/bestpractice-codeartsagent/codeartsagent_bp_0053.html)
2. 安装完成后重开 IDE。在 PowerShell 中执行以下命令，确认安装包中的 `hcloud.exe` 能返回版本号。后续命令在同一个终端运行。

   ```powershell
   $hcloudPath = Join-Path $env:USERPROFILE '.codeartsdoer\clis\hcloud.exe'
   & $hcloudPath version
   ```

### 1.3 初始化云端认证并验证连接

使用对 CodeArts 项目有访问权限的 IAM 用户。首次配置时，在华为云国际站 **我的凭证 → 访问密钥** 创建并下载访问密钥（AK/SK），接着在本机终端交互初始化 KooCLI。区域选择套餐所在区域，本例为**亚太-新加坡（`ap-southeast-3`）**，配置名用 `default`。已有可用配置时可沿用，并在查询命令中填写对应的配置名。[华为云国际站访问密钥](https://console-intl.huaweicloud.com/iam/#/mine/accessKey)

```powershell
& $hcloudPath configure init
```

先在终端调用 CodeArts 项目列表接口，验证凭证和区域配置。能返回项目列表即表示接口调用成功。尚未创建项目时，列表可以为空。

```powershell
& $hcloudPath ProjectMan ListProjectsV4 --cli-region=ap-southeast-3 --cli-profile=default --cli-output=json --limit=5 --offset=0
```

然后在 CodeArts Agent IDE 新建会话，用下面的提示词确认 Agent 自身也能通过工具链查询云端项目。

```text
请用 CodeArts DevOps 工具链通过 KooCLI（hcloud）查询亚太-新加坡（ap-southeast-3）当前账号可见的 CodeArts 项目。
本次只查询，返回项目名称和项目 ID。没有可见项目时返回空列表。
```

## 2. 验证并导入基线代码

### 2.1 克隆 FastCRM 并在本地运行

示例仓库是 `hhuang37/fastcrm-base`，基线来自上游 FastCRM 0.1.1 的 `b2f9a42`。首次运行时，将示例仓库克隆到本地。已有副本时直接打开该目录。[示例仓库](https://github.com/hhuang37/fastcrm-base) · [上游基线](https://github.com/predictivelabsai/FastCRM/commit/b2f9a42)

```powershell
Set-Location 'D:\work\inspire'
git clone https://github.com/hhuang37/fastcrm-base.git
Set-Location '.\fastcrm-base'

python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe web_app.py
```

服务启动后，使用仓库 README 中的演示账号登录，确认可以打开 **Sales Dashboard**。需要填充示例商机时，按 README 中的步骤运行 `seed.py`。[本地 FastCRM 登录页](http://localhost:5006/login) · [FastCRM README](https://github.com/hhuang37/fastcrm-base#quickstart-native)

![本地登录后打开 FastCRM Sales Dashboard](./images/02-local-dashboard.png)

### 2.2 创建 Scrum 项目和 Repo 仓库

1. 在 CodeArts 首页打开 **All Projects → Create**，选择 **Scrum** 模板，项目名填写 `fastcrm-base`。

   ![CodeArts 首页 All Projects 中的 Create 入口](./images/03a-all-projects.png)

   ![在 Select Template 页面选择 Scrum](./images/03b-scrum-template.png)

   ![CodeArts 中创建 fastcrm-base Scrum 项目](./images/03-scrum-project.png)

2. 在项目中进入 **Code → Repo → Create Repository**。选择 **Custom**，仓库名填写 `fastcrm-base`。演示勾选了 **Generate README**，创建后 `master` 上已有一个初始化提交。

   ![CodeArts Repo 的 Create Repository 入口](./images/03c-repo-entry.png)

   ![选择 Custom 创建代码仓](./images/03d-repo-custom.png)

   ![填写 fastcrm-base 仓库名并勾选 Generate README](./images/03e-repo-init.png)

3. 在仓库 **Code** 页打开分支下拉菜单，点击 **Create Branch**，基于 `master` 创建 `main`。进入 **Settings → Repository Management → Repository Settings**，将 **Default Branch** 改为 `main`，点击 **Submit** 后核对分支列表。

   ![仓库分支下拉菜单中的 Create Branch 入口](./images/04a-branch-menu.png)

   ![基于 master 创建 main 分支](./images/04b-create-main.png)

   ![仓库设置中将 Default Branch 改为 main](./images/04-default-branch.png)

4. 从仓库的 **Clone / Download** 复制 SSH 地址。在 **Set SSH Keys → Add SSH Key** 中登记本机的 SSH **公钥**，并确认当前账号对仓库有推送权限。

   ![CodeArts Repo 页面中的 Set SSH Keys 入口](./images/04c-ssh-keys-entry.png)

   ![个人设置的 Add SSH Key 入口和已登记的 SSH 公钥](./images/04d-add-ssh-key.png)

### 2.3 通过 Agent 推送代码

在 CodeArts Agent 中打开本地 `fastcrm-base`，替换下面的仓库信息后提交提示词。GitHub 副本和 CodeArts 上由 README 初始化的 `main` 各有提交历史，导入时先把远端初始化提交合入本地分支，再推送。

```text
请将当前工作区的 fastcrm-base 推送到 CodeArts Repo 的 main 分支。
仓库 SSH 地址为 <从 CodeArts Repo 复制的 SSH 地址>，仓库 ID 为 <仓库 ID>。
保留 GitHub 的 origin 远端，把 CodeArts 仓库配置为 codearts 远端。
使用本机已配置的 SSH 凭据。先检查远端 main 的状态，如有初始化提交，
请保留两边的提交历史和原项目源码，处理后再推送。
完成后返回目标分支与提交号，并核对本地和远端的提交一致。
```

回到 **Repo → Code**，选择 `main` 并核对文件树中已有 FastCRM 源码。本次导入后，本地与远端的 `main` 均指向 `f82d327`。后续构建任务使用这个仓库和分支。

![CodeArts Repo 中的 main 分支和基线源码](./images/05-repo-source.png)

## 3. 在 CodeArts Build 手动构建镜像

### 3.1 创建 SWR 组织

在华为云控制台切换到**亚太-新加坡**，打开 **容器镜像服务（SWR）→ 组织（Organizations）→ 创建组织（Create Organization）**。演示组织名为 `hhuang37`，稍后在构建任务中选择该组织。[华为云控制台](https://console.huaweicloud.com/)

### 3.2 配置构建任务并执行

在 `fastcrm-base` 项目进入 **CICD → Build（编译构建）→ Tasks → Create Task**。代码源选 **Repo**，仓库选 `fastcrm-base`，默认分支选 `main`，选择 **Blank Template**。演示中的构建任务名为 `fastcrm-base-31730724`，创建后记下自己的任务名。

进入 **Build Actions → GUI**，执行主机选 **Default Pools**，配置选 **DEFAULT**。添加 **Build Image and Push to SWR** 步骤，并填写下表。

| 配置项 | 演示值 |
| --- | --- |
| 镜像仓库、授权用户 | `SWR`、`Current` |
| 推送区域、组织 | `AP-Singapore`、`hhuang37` |
| 镜像名称、版本 | `fastcrm-base`、`v1.1` |
| 工作目录、Dockerfile 路径 | `.`、`./Dockerfile` |

![构建并推送 SWR 的区域、组织、镜像和 Dockerfile 配置](./images/06-build-swr.png)

确认 `main` 根目录已有 `Dockerfile`，点击 **Save and Execute**。构建成功后，在 **SWR → 我的镜像（My Images）→ fastcrm-base → 版本（Tags）** 确认 `v1.1` 已生成。从镜像拉取命令中复制完整镜像地址，供 CCE 和发布任务使用。

```text
swr.ap-southeast-3.myhuaweicloud.com/hhuang37/fastcrm-base:v1.1
```

![SWR 版本页显示 v1.1 及对应的镜像拉取地址](./images/07-swr-tag.png)

## 4. 在 CCE 部署并验证基线

### 4.1 创建集群和节点

进入亚太-新加坡的 **云容器引擎（CCE）→ 集群（Clusters）→ 购买集群（Buy Cluster）**。以下是截图里的演示配置，集群版本以创建界面可选项和兼容性为准。

| 配置项 | 演示值 |
| --- | --- |
| 集群 | `hhuang-fastcrm`，CCE Standard，按需计费 |
| 版本和规模 | Kubernetes `v1.36`，x86，最多 50 个工作节点，3 个控制节点（HA） |
| VPC 与节点子网 | `vpc-tansj-demo`（`192.168.0.0/16`），`subnet-3a35-tansj`（`192.168.0.0/24`） |
| 网络 | VPC 网络模型，容器网段 `10.0.0.0/16`，默认节点安全组自动生成 |
| 默认插件 | Yangtse CNI、Everest、CoreDNS |

![CCE 集群的控制节点和 VPC 网络配置](./images/08-cce-cluster.png)

集群进入 **Running** 后，点击 **Create Node**。本次新增 **1 个**按需 ECS 虚拟机节点，可用区选 `Random`，规格为 `c9.xlarge.4`（4 vCPU、16 GiB），系统为 `Huawei Cloud EulerOS 3.0`，容器运行时为 `containerd`。示例使用 50 GiB 系统盘、100 GiB 数据盘、密码登录和自动分配的内网 IP，节点 EIP 选 **Do not use**。

节点创建后，到 **Cluster → Nodes** 确认节点状态为 **Running**，且可调度（**Schedulable**），再创建工作负载。

![CCE 节点规格与 containerd 运行时](./images/09-cce-node.png)

### 4.2 创建 FastCRM 工作负载

在 `hhuang-fastcrm` 中打开 **Workloads → Deployments → Create Workload**，新建无状态工作负载。

| 配置项 | 演示值 |
| --- | --- |
| 工作负载、命名空间、副本数 | `fastcrm-base`、`default`、`1` |
| 容器名称 | `container-1` |
| 镜像、拉取策略 | 从 SWR 选择 `fastcrm-base:v1.1`，拉取策略选 **Always** |
| CPU 请求／上限 | `0.25` 核／`0.50` 核 |
| 内存请求／上限 | `256 MiB`／`512 MiB` |
| 高级配置 → 升级 | 滚动升级（Rolling upgrade） |

![CCE 工作负载选择 SWR 镜像并启用 Always 拉取](./images/10-cce-image.png)

在 **Environment Variables → Add Variable** 中核对以下环境变量，截图中的类型均为 **Custom**。

| 变量 | 演示值 | 用途 |
| --- | --- | --- |
| `PAAS_APP_NAME` | `fastcrm-base` | 应用名称 |
| `PAAS_NAMESPACE` | `default` | 工作负载所在命名空间 |
| `FASTCRM_DB` | `/app/fastcrm.sqlite` | 演示 SQLite 数据库路径 |
| `OPENAI_BASE_URL` | `https://api.z.ai/api/paas/v4` | Z.AI 的 OpenAI 兼容接口基础地址 |
| `DEMO_MODE` | `true` | 启用演示登录和合成数据 |

![工作负载的演示数据库与模型地址等环境变量](./images/11-cce-env.png)

在 **Service Settings → Create Service** 中创建 **LoadBalancer** 类型的 Service，选择与集群 VPC 匹配的 ELB。演示中 ELB 监听和 Service 走 **TCP**，容器端口和服务端口均为 `5006`。容器端口应匹配应用监听端口，浏览器则使用 ELB 对外监听的端口。保存后等待工作负载的 Pod 就绪。

![LoadBalancer Service 的 TCP 5006 端口配置](./images/12-cce-service.png)

### 4.3 配置公网入口并验证 Web

1. 打开工作负载详情的 **访问方式（Access Mode）**，从 **LoadBalancer** 类型的 Service 行点击 ELB 链接。

2. 在 ELB **概要（Summary）** 的 IPv4 EIP 区域点击 **Bind**，绑定同区域的公网 EIP。

   ![工作负载 Access Mode 中 LoadBalancer 行的 ELB 链接](./images/13a-elb-service-link.png)

   ![ELB 概要页 IPv4 EIP 区域的 Bind 入口](./images/13b-elb-bind.png)

   ![ELB 概要页显示已绑定 IPv4 公网 EIP](./images/13-elb-eip.png)

3. 在浏览器打开 `http://<ELB 公网 EIP>:5006/login`，登录后检查 Sales Dashboard 能否正常加载。这一步验证从浏览器经 ELB 到 FastCRM 的访问路径。

### 4.4 配置 Pod 公网出口并验证 AI Assistant

AI Assistant 调用模型时，请求从 FastCRM 的 Pod 经公网 NAT 网关发往 Z.AI。为 NAT 的 SNAT 规则准备同区域的可用 IPv4 EIP，浏览器仍通过已绑定 ELB 的 EIP 访问应用。

1. 在 CCE 概览核对集群的 VPC 和实际节点子网。演示集群采用 VPC 网络模型，节点子网为 `subnet-3a35-tansj`（`192.168.0.0/24`）。
2. 打开**网络 → NAT 网关 → 公网 NAT 网关 → 购买公网 NAT 网关**。区域选**亚太-新加坡**，VPC 及子网与 CCE 对应，规格选 **Small**。演示网关名为 `hhuang37`。
3. 网关就绪后打开 **SNAT Rules → Add SNAT Rule**，场景选 **VPC**，源范围选择 CCE 节点所在子网，给规则选择出网用的 EIP。确认网关及规则状态为 **Normal**。[CCE 容器访问公网](https://support.huaweicloud.com/usermanual-cce/cce_10_0400.html)

   ![公网 NAT 的 SNAT 规则覆盖 CCE 节点子网](./images/14-nat-snat.png)

使用 HTTPS 或私有入口登录 FastCRM 并打开 `/byok`。**Provider** 选 **OpenAI**，**Model** 填 `glm-5.3`，录入与 `OPENAI_BASE_URL` 对应的 Z.AI 通用 API Key，点击 **Save key**。页面显示 **Saved** 和 **Active key: OpenAI** 后，回到 Sales Dashboard。[Z.AI API 快速开始](https://docs.z.ai/guides/overview/quick-start)

![BYOK 页面显示已保存的 OpenAI 兼容配置和 glm-5.3 模型](./images/15-byok.png)

在右侧 AI Assistant 输入自然语言问题，例如 `What's in my pipeline right now?`。演示中助手返回了商机总数、金额和各阶段汇总，可与看板同屏核对。需要确认实际模型和出网链路时，再对照后端模型调用记录与 SNAT 配置。

![AI Assistant 对销售漏斗问题生成分阶段汇总](./images/16-ai-answer.png)

## 5. 编排 CodeArts Pipeline

### 5.1 创建流水线并添加三个阶段

在 `fastcrm-base` 项目打开 **CICD → Pipeline → 新建流水线**。名称填写 `fastcrm-pipeline`，来源选 **Repo**，编排方式选 **Graphical**，仓库选 `fastcrm-base`，默认分支选 `main`。点击下一步，选择 **Blank Template** 并确认。

![流水线关联 fastcrm-base 仓库和 main 分支](./images/17-pipeline-source.png)

按顺序添加三个阶段，每个阶段放一个任务。

| 阶段 | 添加任务 | 配置 |
| --- | --- | --- |
| `Stage_1` | **Check → Check** | 引用本项目的 `fastcrm-base` 代码检查任务。需要新建时，用空白模板并选择 `fastcrm-base`／`main`。提交检查模式选 `Full`，MR 检查模式选 `Current Setting`。 |
| `Stage_2` | **Build → Build** | 引用第 3 节通过手动验证的构建任务，演示中为 `fastcrm-base-31730724`。制品标识（Artifact Identifier）留空。 |
| `Stage_3` | **部署 → Kubernetes发布** | 选择 CCE 中已有的 `fastcrm-base` 工作负载，用镜像升级方式发布。 |

![Check、Build 和 Kubernetes发布在三个阶段依次执行](./images/18-pipeline-stages.png)

在 **Kubernetes发布** 中填写以下参数，镜像版本与 Build 推送的标签保持一致。

| 配置项 | 演示值 |
| --- | --- |
| 部署用户 | 当前用户 |
| 集群类型、区域、集群 | CCE、亚太-新加坡、`hhuang-fastcrm` |
| 命名空间、工作负载、容器 | `default`、`fastcrm-base`、`container-1` |
| 部署方式、策略、超时 | 镜像升级、滚动、10 分钟 |
| 镜像地址 | `swr.ap-southeast-3.myhuaweicloud.com/hhuang37/fastcrm-base:v1.1` |

![Kubernetes发布任务指向 CCE 工作负载和 SWR 镜像](./images/19-pipeline-deploy.png)

在 SWR 打开 **My Images（我的镜像）→ fastcrm-base → Tags（版本）**，找到 `v1.1` 行的 **Image Pull Command**。复制 `docker pull` 后面的完整镜像地址，包含末尾的 `:v1.1`，填入发布任务的 **镜像地址**。

![SWR 的 v1.1 版本行标出了 Image Pull Command](./images/07-swr-tag.png)

### 5.2 配置触发条件并手动试跑

在流水线编辑页打开 **Trigger Settings（触发设置）**。选择 `fastcrm-base` 仓库，启用 **Code commit（代码提交）**，分支筛选设置为 **Include `main`**，路径筛选留空。演示配置中 **Merge request** 和 **Tag creation** 均关闭。保存后确认触发设置已生效。

![代码提交触发设置以 main 为包含分支](./images/20-pipeline-trigger.png)

先手动执行一次，验证三个阶段能接续运行。演示的 **#1** 运行类型为 **Manual**，使用 `main` 的提交 `f82d327e`，**Check、Build、Kubernetes发布**均成功。

![第 1 次流水线手动执行的三个阶段均成功](./images/21-pipeline-manual.png)

## 6. 用 Agent 创建主题切换需求

下图展开了总图中的 **CodeArts Agent IDE**。在同一个 IDE 里为产品经理、SE 和开发人员分别开启会话，按图中的工作项编号交接。

![FastCRM 主题切换的三角色交接。产品经理创建 Epic、Feature、Story，SE 根据 Story 创建子 Task，开发人员读取 Task 和父 Story，提交关联 Task 的 MR。](./images/00-fastcrm-req-flow.svg)

[打开三角色架构图（HTML）](./images/00-fastcrm-req-flow.html)

演练时也可以让三个会话分别读取演示 Skill，再给出各自的角色和本次输入。[三角色 Skill Demo](./fastcrm-req-flow-demo/SKILL.md)

PM、SE、开发、测试、运维五个角色共用的完整工作流是 [`/req-flow` Skill](./req-flow/SKILL.md)，其中 `references/` 下是 CodeArts CLI 参考、配置说明和 mock 后端说明。

### 6.1 产品经理创建 Epic、Feature 和 Story

产品经理可以先说一句需求：「晚上看商机时，能一键切换深浅色，并记住我上次的选择吗？」在 CodeArts Agent 中选择 `fastcrm-base` Scrum 项目。下方两版是首次演示用的完整提示词，使用演示项目的实际项目 ID 和仓库 SSH 地址。先核对 Agent 列出的工作项，确认后再创建。

**中文提示词**

```text
请在 CodeArts Req 的 fastcrm-base 项目（project_id 6dd86f9d0ca445f5815727acccca48b6，Scrum）中创建一组工作项，用于 FastCRM 基础仓的第一次增量开发。本次只创建工作项，不要创建仓库、不要写代码、不要建流水线。

背景：
- CodeArts 代码仓：fastcrm-base，SSH 地址 git@codehub.devcloud.ap-southeast-3.huaweicloud.com:6dd86f9d0ca445f5815727acccca48b6/fastcrm-base.git
- 代码基线：FastCRM 0.1.1，源自 https://github.com/predictivelabsai/FastCRM 的 commit b2f9a42
- 本次增量：深色/浅色主题切换，改动集中在 web/layout.py、web_app.py、tests/test_access.py
- 本项目是独立的 fastcrm-base 项目，和 CRM 项目里的旧工作项不是同一套；只在本项目内查重，不要跨项目引用旧 ID
- 当前项目是新建的 Scrum 项目，理论上没有工作项；创建前仍请查重，如果已有同名或同义工作项，先列出来问我，不要重复创建

要创建的结构（类型映射：Epic=5、Feature=6、Story=7）：
1. Epic
   标题：FastCRM 界面体验提升
   描述：在 FastCRM 0.1.1 基础仓上做界面体验改进，首个迭代聚焦主题外观。范围限定在 web/layout.py 与登录页样式，不改动业务数据模型和接口。
   优先级：中
2. Feature，父级为上面的 Epic
   标题：深色/浅色主题切换
   描述：为 FastCRM 提供可持久化的深色/浅色主题，覆盖 Dashboard、Deals、Leads、Tasks、Contacts、Organizations、AI 助手和登录页。
   优先级：中
3. Story，父级为上面的 Feature
   标题：顶栏增加主题切换按钮并记住选择
   描述：作为 FastCRM 用户，我希望在顶栏一键切换深色/浅色主题，并在刷新和页面跳转后保持选择，以便在不同光线下舒适使用。
   验收标准：
   1. 顶栏出现主题切换按钮，点击在深色/浅色间切换，无需刷新。
   2. 选择写入 localStorage，刷新、跳转、重新登录后仍生效。
   3. 深色下 Dashboard、Deals、Leads、Tasks、Contacts、Organizations、AI 助手和登录页的文字、卡片、表格、表单可读，无浅色残留。
   4. 浅色模式与改造前视觉一致，现有测试通过。
   优先级：中
   预计工时：4 小时

执行要求：
- 创建前把三条的标题、类型、父级、优先级、预计工时列成一张表给我确认，确认后再写入
- 按 Epic → Feature → Story 顺序创建，先建 Epic 拿到 ID，再建 Feature 并设置 parent_issue_id，最后建 Story 并设置 parent_issue_id
- 状态用 Scrum 工作流的第一个节点（新建）
- 创建后返回每个工作项的 ID、类型、标题和访问链接
- 必填字段按项目默认值处理；需要我决定的先问我，不要猜
```

**English prompt**

```text
Please create a set of work items in the CodeArts Req project "fastcrm-base" (project_id 6dd86f9d0ca445f5815727acccca48b6, Scrum) for the first incremental development on the FastCRM base repository. For this task, only create work items. Do not create a repository, write code, or create a pipeline.

Context:
- CodeArts repository: fastcrm-base, SSH: git@codehub.devcloud.ap-southeast-3.huaweicloud.com:6dd86f9d0ca445f5815727acccca48b6/fastcrm-base.git
- Code baseline: FastCRM 0.1.1, sourced from https://github.com/predictivelabsai/FastCRM at commit b2f9a42
- Increment: dark/light theme toggle, changes concentrated in web/layout.py, web_app.py, and tests/test_access.py
- This is an independent fastcrm-base project. It is not the same set of work items as the old ones in the CRM project. Only check for duplicates within this project; do not reference old IDs from another project.
- This is a new Scrum project and should normally have no work items. Still check for duplicates before creating. If a work item with the same or similar title already exists, list it and ask me whether to reuse it or create a new one. Do not create duplicates.

Work item structure (type mapping: Epic=5, Feature=6, Story=7):
1. Epic
   Title: Improve the FastCRM UI experience
   Description: Improve the UI experience of the FastCRM 0.1.1 base repository. The first iteration focuses on theme appearance. Scope is limited to web/layout.py and the login page styles; do not change the business data model or APIs.
   Priority: Medium
2. Feature, parent = the Epic above
   Title: Dark/light theme toggle
   Description: Provide a persistent dark/light theme for FastCRM, covering Dashboard, Deals, Leads, Tasks, Contacts, Organizations, the AI assistant, and the login page.
   Priority: Medium
3. Story, parent = the Feature above
   Title: Add a theme toggle to the top bar and remember the choice
   Description: As a FastCRM user, I want to switch between dark and light themes from the top bar and keep my choice across refreshes and page navigation, so I can use the app comfortably in different lighting.
   Acceptance criteria:
   1. A theme toggle button appears in the top bar. Clicking it switches between dark and light without a page reload.
   2. The choice is stored in localStorage and survives refresh, navigation, and re-login.
   3. In dark mode, text, cards, tables, and forms are readable on Dashboard, Deals, Leads, Tasks, Contacts, Organizations, the AI assistant, and the login page, with no light-colored leftovers.
   4. Light mode looks the same as before the change, and existing tests pass.
   Priority: Medium
   Estimated work hours: 4

Execution requirements:
- Before creating anything, present the three items in a table with title, type, parent, priority, and estimated work hours, and wait for my confirmation.
- Create in the order Epic -> Feature -> Story. Create the Epic first and capture its ID, then create the Feature with parent_issue_id set to the Epic ID, then create the Story with parent_issue_id set to the Feature ID.
- Use the first node of the Scrum workflow as the status (New).
- After creation, return each work item's ID, type, title, and URL.
- Use project defaults for required fields. If a field needs my decision, ask me instead of guessing.
```

演示使用英文提示词。创建后打开 **CodeArts Req** 的需求列表，检查父子层级和初始状态，把实际创建的 Story ID 交给 SE。

| 类型 | 演示 ID | 标题 | 父项 |
| --- | --- | --- | --- |
| Epic | `#3753221` | Improve the FastCRM UI experience | — |
| Feature | `#3753222` | Dark/light theme toggle | `#3753221` |
| Story | `#3753223` | Add a theme toggle to the top bar and remember the choice | `#3753222` |

![CodeArts Req 展示 Epic、Feature、Story 的层级及 New 状态](./images/22-req-tree.png)

### 6.2 SE 接手 Story 并创建 Task

在同一个 IDE 里新建 SE 会话，打开 `fastcrm-base` 工作区。SE 凭产品经理交来的 Story `#3753223`，从 Req 读取需求和验收标准，再对照主题增量前的代码基线做技术拆解。复现时填入自己的项目 ID 和上一步返回的 Story ID。

这次改动可以收在一条子 Task「实现深浅色主题切换与偏好保存」里，下面三项写进 Task 的描述。

| 范围 | 技术动作和完成条件 |
| --- | --- |
| 顶栏与业务页 `web/layout.py` | 在共用布局增加主题开关，用 `localStorage` 记录选择。顶栏点按即时生效，刷新或进入其他业务页时恢复同一主题，深色下的文字、卡片、表格和表单保持可读。 |
| 登录页 `web_app.py` | 登录页复用主题初始化。退出后登录页仍应用已选主题，再次登录后业务页继续沿用该选择。 |
| 回归 `tests/test_access.py` 及本地页面 | 运行 `pytest`，按第 7.3 节检查关键页面的浅色、深色、刷新、跳转和重新登录。 |

**中文提示词**

```text
我是 FastCRM 的 SE。请在 CodeArts Req 的 fastcrm-base Scrum 项目（project_id 6dd86f9d0ca445f5815727acccca48b6）读取 Story #3753223 的描述和验收标准。

结合当前 fastcrm-base 工作区的布局、登录页和现有测试，把需求整理成一条「实现深浅色主题切换与偏好保存」Task 草稿。写清改动位置、实现步骤和可观察的完成条件，并对应到 Story 的验收标准。

我确认草稿后，请在同一项目内查重，复用已有同义子项或在 #3753223 下创建 Task（tracker_id=2，parent_issue_id=3753223）。创建后回读父项，返回实际 Task 编号、链接和完成条件。本次只做技术拆解和工作项操作。
```

**English prompt**

```text
I am the SE for FastCRM. Read Story #3753223 and its acceptance criteria in the CodeArts Req Scrum project fastcrm-base (project_id 6dd86f9d0ca445f5815727acccca48b6).

Inspect the shared layout, login page, and existing tests in the fastcrm-base workspace. Draft one Task named "Implement dark/light theme switching and persist the preference". Describe the affected files, implementation steps, and observable completion criteria. Tie them to the Story's acceptance criteria.

After I confirm the draft, check for an equivalent child in the same project. Reuse it or create a Task under #3753223 (tracker_id=2, parent_issue_id=3753223). Read the Task back to verify its parent, then return its actual ID, link, and completion criteria. Limit this session to technical breakdown and work item operations.
```

演示使用英文提示词补录子 Task，当时工作区已包含主题提交 `be9e758`。

1. **读取 Story 并起草 Task**。在 SE 会话发送提示词。Agent 读取 Story `#3753223`，检查共用布局、登录页和测试，再整理 Task 草稿供确认。

   ![SE 会话中的 Agent 开始读取 Story #3753223 并检查工作区](./images/22a-se-read-story.png)

2. **确认草稿并创建 Task**。核对草稿的改动范围和完成条件后，确认创建。演示中 Agent 在项目内查重后创建了子 Task `#3753534`，并返回详情入口和四条完成条件。

   ![Agent 返回子 Task #3753534 的控制台路径和四条完成条件](./images/22b-se-task-result.png)

3. **在 Req 查看工作项层级**。打开 **CodeArts Req → Work Items**，在树形列表展开 Story `#3753223`，确认其下显示子 Task `#3753534`，状态为 **New**。

   ![Req 工作项树显示 Story #3753223 下的子 Task #3753534 和 New 状态](./images/22c-req-task-tree.png)

4. **核对 Task 详情并交接**。打开 Task 详情，在 **Description** 中点击 **More** 展开完整描述，核对改动文件、实现步骤和完成条件。在 **ParentId** 核对父项为 Story `#3753223`，再把 Task 编号交给开发。

   ![Task #3753534 的详情显示实现步骤和 ParentId 字段](./images/22d-req-task-detail.png)

## 7. 从 Task 或 Story 开发到上线验收

### 7.1 让 Agent 开发并提交 MR

开发人员在本地 `fastcrm-base` 工作区新建会话。用第 6.2 节交接的 Task 编号替换提示词中的 `<WORK_ITEM_ID>`，Agent 会读 Task 的工作范围和父 Story 的验收标准。直接从 Story 开发时，填入 Story 编号。复现时也要换成自己的项目 ID 和仓库地址。

若要提交本次主题改动的 MR，在第 2 节导入基线代码后、`main` 尚未包含主题功能时运行下方提示词。使用已交付的演示仓库时，可以按本节回看原 MR。

**中文提示词**

```text
你在 CodeArts 的 fastcrm-base 项目（project_id 6dd86f9d0ca445f5815727acccca48b6）和 fastcrm-base 代码仓（SSH：git@codehub.devcloud.ap-southeast-3.huaweicloud.com:6dd86f9d0ca445f5815727acccca48b6/fastcrm-base.git）里工作。请用中文回复。

请实现 CodeArts Req 工作项 #<WORK_ITEM_ID>。先查询工作项类型。若是 Task，读取 Task 的描述和父 Story 的完整验收标准，按 Task 划定的范围实现。若是 Story，按其描述和验收标准实现。

1. 在 fastcrm-base 工作区给出不超过 8 行的实现计划。
2. 从 main 切分支 feature/theme-toggle-<WORK_ITEM_ID>，提交信息带工作项编号。
3. 运行 pytest，并在 http://localhost:5006/login 按工作项验收标准验证主题切换和偏好保留，报告结果。
4. 推送分支并创建目标为 main 的 MR。在 Repo 的关联工作项栏选中本次 Task 或 Story，返回 MR 链接、关联编号和验证结果。MR 留待人工评审和合并。
```

**English prompt**

```text
You are working in the CodeArts project "fastcrm-base" (project_id 6dd86f9d0ca445f5815727acccca48b6) and the repository "fastcrm-base" (SSH: git@codehub.devcloud.ap-southeast-3.huaweicloud.com:6dd86f9d0ca445f5815727acccca48b6/fastcrm-base.git).

Implement CodeArts Req work item #<WORK_ITEM_ID>. Look up its type first. For a Task, read its description and the parent Story's full acceptance criteria, then implement the Task's scope. For a Story, use its own description and acceptance criteria.

1. Give me an implementation plan of up to 8 lines for the fastcrm-base workspace.
2. Create feature/theme-toggle-<WORK_ITEM_ID> from main. Include the work item ID in the commit message.
3. Run pytest. At http://localhost:5006/login, verify theme switching and preference persistence against the acceptance criteria and report the results.
4. Push the branch and open an MR targeting main. Select the Task or Story in the Repo work item association field. Return the MR link, associated ID, and verification results. Leave review and merge to a human.
```

本地验收通过后，在 **Repo → 合并请求（Merge Requests）** 打开 MR，核对目标分支为 `main`。若 Agent 只完成了推送，在这里手动创建 MR。打开详情页右侧的 **CodeArts Req Work Items to Associate**，选中本次实际使用的工作项。走 Task 路径时，从关联栏点开 Task，并在 Req 检查父 Story 是否与 SE 交接时一致。人工评审通过后再合入 `main`。[CodeArts Repo 工作项关联操作](https://support.huaweicloud.com/usermanual-codeartsrepo/codeartsrepo_03_0056.html)

**原演示记录**

首次演示从 Story `#3753223` 直接开发。Agent 修改了 `web/layout.py`、`web_app.py` 和 `tests/test_access.py`，在顶栏加入主题开关，用 `localStorage` 的 `crmTheme` 保存选择。Agent 报告本地 `pytest` 为 **14 passed，1 warning**，并推送了提交 `be9e758`。原 MR `!1` 的源分支为 `feature/theme-toggle-3753223`，目标分支为 `main`，评审后人工合入。

![Agent 汇报从 Story 直接开发的测试结果、主题提交、分支推送和 MR](./images/23-agent-result.png)

![CodeArts Repo 中原演示的 MR !1 及其源分支和目标分支](./images/24-mr.png)

### 7.2 核对自动运行和镜像部署

回到 **CICD → Pipeline → 执行历史**。演示的第 **#2** 次运行显示 **Push**，分支为 `main`，提交为 `022d6013`，提交说明对应主题分支的合并。它符合第 5 节的代码提交触发条件。打开运行详情，核对 **Check → Build → Kubernetes发布** 均成功，并确认 Build 使用了这次合并后的提交。

![运行历史显示第 2 次流水线由 main 的 Push 触发](./images/25-pipeline-push.png)

![第 2 次流水线的 Check、Build 和 Kubernetes发布均成功](./images/26-pipeline-result.png)

本次构建和发布复用 `v1.1` 标签。演示随后进入 **CCE → 工作负载 → fastcrm-base → More → Redeploy**，让新 Pod 按 **Always** 拉取策略获取镜像。截图中的 `1/2` 是新旧 Pod 替换过程中的状态。等新 Pod 就绪、旧 Pod 退出后，确认工作负载回到 `1/1`。

![CCE 工作负载 More 菜单中的 Redeploy 操作](./images/27-cce-redeploy.png)

![新 Pod 运行、旧 Pod 正在退出时的滚动替换状态](./images/27a-cce-rollout.png)

核对本次发布版本时，将 Build 推送记录中的镜像摘要与新 Pod 的 `imageID` 对照。若 SQLite 和 BYOK 数据保存在容器内，Pod 换新后要检查演示数据和 Key 是否需要重新初始化或录入。

### 7.3 验收深浅色主题

通过第 4 节配置的入口打开 FastCRM。截图记录了登录后的 Dashboard 在浅色和深色两种状态下的效果，顶栏按钮随当前主题切换月亮和太阳图标。按 Story 标准继续检查以下行为。

1. 点击顶栏按钮，确认页面即时换色。
2. 刷新、跳转业务页面、退出并重新登录，检查主题选择是否保留。
3. 查看 Dashboard、Deals、Leads、Tasks、Contacts、Organizations、AI Assistant 和登录页，检查文字、卡片、表格、表单的可读性以及浅色模式的原有观感。

**浅色主题**

![FastCRM 浅色 Dashboard，顶栏提供月亮图标](./images/28-theme-light.png)

**深色主题**

![FastCRM 深色 Dashboard，顶栏提供太阳图标](./images/29-theme-dark.png)

## 参考资料

- [华为云 CodeArts 最佳实践](https://huaweicloud.csdn.net/69d1044a54b52172bc66f031.html)
- [FastCRM 的 Telegram 任务通知｜`/req-flow` 从需求到上线](./telegram/README.zh-CN.md)
- [`/req-flow` Skill 物料](./req-flow/SKILL.md)：安装到 CodeArts 的完整 Skill，含 `references/` 下的 CLI 参考、配置说明和 mock 后端说明
