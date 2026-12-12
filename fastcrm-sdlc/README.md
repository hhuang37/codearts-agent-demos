# Build and Deliver FastCRM from Scratch with CodeArts

> Language: **English** ｜ [简体中文](README.zh-CN.md)

> [English slides](https://huaweiaislides.qwadada.workers.dev/ppts/fastcrm/inspire?lang=en#slide=1) ｜ [中文版演示文稿](https://huaweiaislides.qwadada.workers.dev/ppts/fastcrm/inspire?lang=zh#slide=1)

## What This Demo Shows

- **From hand-offs to one workflow:** the same requirement, a light/dark theme toggle, used to pass through five roles that each drove their own tool and checked every hand-off. Now CodeArts Agent runs it through a single [`/req-flow`](./req-flow/SKILL.md).
- **Five roles on one requirement ID:** the product manager, SE, developer, tester, and ops engineer all work under the same requirement ID, so hand-offs no longer rely on verbal briefs and progress is traced by requirement.
- **CodeArts drives the tools, people review:** writing the demand, splitting tasks, coding, passing checks, and releasing are carried out by CodeArts through Req, Repo, TestPlan, Check, and Pipeline; people confirm and review. The slide states an end-to-end efficiency target of 50%+. [English slides](https://huaweiaislides.qwadada.workers.dev/ppts/fastcrm/inspire?lang=en#slide=1) ｜ [中文版演示文稿](https://huaweiaislides.qwadada.workers.dev/ppts/fastcrm/inspire?lang=zh#slide=1)

![CodeArts Agent uses /req-flow to coordinate five roles under one requirement ID, from writing the requirement to release.](./images/00-what-this-demo-shows-en.png)

![FastCRM delivery and runtime architecture. A CodeArts Req Story is broken down into a Task linked to a merge request in CodeArts Repo. CodeArts Pipeline checks the code, builds the image, and deploys to CCE. The browser connects through ELB and an EIP, and FastCRM calls the model API through a public NAT gateway.](./images/00-fastcrm-architecture-en.png)

Using FastCRM as the example, first run the application locally, import the code into CodeArts Repo, and build the image and deploy it to CCE manually. Once the baseline is verified, use CodeArts Agent to create the "light and dark theme toggle" requirement, implement it, and open a merge request, then deliver the update through the pipeline.

The `/req-flow` skill files used by all five roles are in [req-flow/SKILL.md](./req-flow/SKILL.md). For the full record of delivering the "Telegram task notifications" requirement through the same `/req-flow`, see [FastCRM Telegram task notifications | `/req-flow` from requirement to release](./telegram/README.zh-CN.md) (zh-CN).

All cloud resources in the demo are in **AP-Singapore (`ap-southeast-3`)**. The project, repository, and workload are each named `fastcrm-base`, and the repository's default branch is `main`. When reproducing the demo, replace the project ID, SSH URL, image organization, and public IP address with your own resource values.

## 1. Set up CodeArts

### 1.1 Install the IDE and subscribe to CodeArts

1. Install **CodeArts Agent IDE** and make sure Git and Python are available. The local commands use Windows PowerShell. The container image uses Python 3.12.
2. Sign in to the Huawei Cloud international console and subscribe to CodeArts in **AP-Singapore**. The demo uses **CodeArts Combo → CodeArts Basic** with **five seats**. In **CodeArts → Resources**, confirm that the resource status is **Normal**, then click **Go to Workspace**.

   ![CodeArts resources page showing the Basic edition and five seats](./images/01-codearts-resource.png)

### 1.2 Install the CodeArts DevOps toolchain and KooCLI

The CodeArts DevOps package includes CodeArts-specific agents, skills, and **KooCLI (`hcloud`)**. The IDE calls `hcloud` through those agents and skills, and `hcloud` calls the CodeArts APIs in the cloud. The later steps that query repositories, read or create Req work items, and operate pipelines all depend on this connection.

1. Open an empty workspace in CodeArts Agent IDE. Follow the **Preparations** section of the international guide to download and extract the CodeArts DevOps package, then run `install.bat` from the extracted directory. If you use the Chinese IDE installation flow, install the `codearts-devops-install` skill from **Preparations**, then send the prompt `安装CodeArts DevOps插件`. [International installation guide](https://support.huaweicloud.com/intl/en-us/bestpractice-codeartsagent/codeartsagent_bp_0053.html) · [Chinese installation guide](https://support.huaweicloud.com/bestpractice-codeartsagent/codeartsagent_bp_0053.html)
2. Restart the IDE after installation. In PowerShell, run the following command to confirm that the installed `hcloud.exe` returns a version. Run the remaining commands in the same terminal.

   ```powershell
   $hcloudPath = Join-Path $env:USERPROFILE '.codeartsdoer\clis\hcloud.exe'
   & $hcloudPath version
   ```

### 1.3 Initialize cloud authentication and verify the connection

Use an IAM user with access to the CodeArts project. On first setup, create and download an access key (AK/SK) from **My Credentials → Access Keys** in the Huawei Cloud international console, then initialize KooCLI interactively in the local terminal. Select the region where your CodeArts subscription is provisioned; this example uses **AP-Singapore (`ap-southeast-3`)** and the profile name `default`. If you already have a working profile, keep it and use its name in the query command. [Huawei Cloud international access keys](https://console-intl.huaweicloud.com/iam/#/mine/accessKey)

```powershell
& $hcloudPath configure init
```

First call the CodeArts project list API from the terminal to verify the credentials and region. A project list means the API call succeeded. The list can be empty if you have not created a project yet.

```powershell
& $hcloudPath ProjectMan ListProjectsV4 --cli-region=ap-southeast-3 --cli-profile=default --cli-output=json --limit=5 --offset=0
```

Then start a new session in CodeArts Agent IDE and use the following prompt to confirm that the agent can also query cloud projects through the toolchain.

```text
Use the CodeArts DevOps toolchain and KooCLI (hcloud) to list the CodeArts projects visible to the current account in AP-Singapore (ap-southeast-3).
This is a read-only query. Return each project name and project ID. Return an empty list if no projects are visible.
```

## 2. Run and import the baseline

### 2.1 Clone and run FastCRM locally

The demo repository is `hhuang37/fastcrm-base`. Its baseline is FastCRM 0.1.1 from upstream commit `b2f9a42`. For the first run, clone the demo repository locally. If you already have a copy, open that directory. [Demo repository](https://github.com/hhuang37/fastcrm-base) · [Upstream baseline](https://github.com/predictivelabsai/FastCRM/commit/b2f9a42)

```powershell
Set-Location 'D:\work\inspire'
git clone https://github.com/hhuang37/fastcrm-base.git
Set-Location '.\fastcrm-base'

python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe web_app.py
```

When the server starts, sign in with the demo account listed in the repository README and confirm that the **Sales Dashboard** loads. To populate sample deals, run `seed.py` as described in the README. [Local FastCRM sign-in page](http://localhost:5006/login) · [FastCRM README](https://github.com/hhuang37/fastcrm-base#quickstart-native)

![FastCRM Sales Dashboard after local sign-in](./images/02-local-dashboard.png)

### 2.2 Create the Scrum project and repository

1. From the CodeArts homepage, go to **All Projects → Create**, choose the **Scrum** template, and name the project `fastcrm-base`.

   ![Create option under All Projects on the CodeArts homepage](./images/03a-all-projects.png)

   ![Scrum selected on the Select Template page](./images/03b-scrum-template.png)

   ![Creating the fastcrm-base Scrum project in CodeArts](./images/03-scrum-project.png)

2. In the project, go to **Code → Repo → Create Repository**. Choose **Custom** and name the repository `fastcrm-base`. The demo selects **Generate README**, so `master` already has an initial commit after creation.

   ![Create Repository option in CodeArts Repo](./images/03c-repo-entry.png)

   ![Selecting Custom to create the repository](./images/03d-repo-custom.png)

   ![Repository name fastcrm-base with Generate README selected](./images/03e-repo-init.png)

3. On the repository's **Code** page, open the branch menu and click **Create Branch**. Create `main` from `master`. Go to **Settings → Repository Management → Repository Settings**, set **Default Branch** to `main`, click **Submit**, and verify the change in the branch list.

   ![Create Branch option in the repository branch menu](./images/04a-branch-menu.png)

   ![Creating main from master](./images/04b-create-main.png)

   ![Setting the repository default branch to main](./images/04-default-branch.png)

4. Copy the SSH URL from **Clone / Download**. Go to **Set SSH Keys → Add SSH Key** to register your local SSH **public key**, and confirm that your account has permission to push to the repository.

   ![Set SSH Keys option in CodeArts Repo](./images/04c-ssh-keys-entry.png)

   ![Add SSH Key option and a registered public key in account settings](./images/04d-add-ssh-key.png)

### 2.3 Push the code with CodeArts Agent

Open the local `fastcrm-base` workspace in CodeArts Agent, replace the repository details in the prompt below, and submit it. The GitHub copy and the README-initialized `main` branch in CodeArts each have their own commit history. When importing, merge the remote initialization commit into your local branch first, then push.

```text
Push fastcrm-base from the current workspace to the main branch in CodeArts Repo.
Use <SSH URL copied from CodeArts Repo> as the repository SSH URL and <repository ID> as the repository ID.
Keep origin pointing to GitHub and configure the CodeArts repository as the codearts remote.
Use the local SSH credentials already configured. Check the status of remote main first. If it has an
initialization commit, preserve both commit histories and the original project source, then push.
When finished, report the target branch and commit hash, and verify that the local and remote commits match.
```

Return to **Repo → Code**, select `main`, and check that the FastCRM source files appear in the file tree. After this import, local and remote `main` both point to `f82d327`. The later build task uses this repository and branch.

![FastCRM baseline source files on main in CodeArts Repo](./images/05-repo-source.png)

## 3. Build the container image manually in CodeArts Build

### 3.1 Create an SWR organization

In the Huawei Cloud console, switch to **AP-Singapore** and open **SoftWare Repository for Container (SWR) → Organizations → Create Organization**. The demo organization name is `hhuang37`. Select that organization later when you configure the build task. [Huawei Cloud console](https://console.huaweicloud.com/)

### 3.2 Configure and run the build task

In the `fastcrm-base` project, open **CICD → Build → Tasks → Create Task**. Select **Repo** as the source, `fastcrm-base` as the repository, and `main` as the default branch, then choose **Blank Template**. The demo task is named `fastcrm-base-31730724`. Record the name of your task after creation.

Open **Build Actions → GUI**, select **Default Pools** for the build host, and select the **DEFAULT** configuration. Add **Build Image and Push to SWR** and enter the settings below.

| Setting | Demo value |
| --- | --- |
| Image repository and authorized user | `SWR`, `Current` |
| Push region and organization | `AP-Singapore`, `hhuang37` |
| Image name and tag | `fastcrm-base`, `v1.1` |
| Working directory and Dockerfile path | `.`, `./Dockerfile` |

![Build Image and Push to SWR settings for region, organization, image, and Dockerfile](./images/06-build-swr.png)

Confirm that `Dockerfile` is in the root of `main`, then click **Save and Execute**. After the build succeeds, open **SWR → My Images → fastcrm-base → Tags** and confirm that `v1.1` is listed. Copy the full image address from the image pull command for use in CCE and the release task.

```text
swr.ap-southeast-3.myhuaweicloud.com/hhuang37/fastcrm-base:v1.1
```

![SWR Tags page showing v1.1 and its image pull command](./images/07-swr-tag.png)

## 4. Deploy and verify the baseline in CCE

### 4.1 Create the cluster and a worker node

In AP-Singapore, open **Cloud Container Engine (CCE) → Clusters → Buy Cluster**. The table shows the demo configuration in the screenshots. Choose a cluster version that is available and compatible in the console.

| Setting | Demo value |
| --- | --- |
| Cluster | `hhuang-fastcrm`, CCE Standard, pay-per-use billing |
| Version and size | Kubernetes `v1.36`, x86, up to 50 worker nodes, three control nodes for high availability |
| VPC and node subnet | `vpc-tansj-demo` (`192.168.0.0/16`), `subnet-3a35-tansj` (`192.168.0.0/24`) |
| Networking | VPC network model, container CIDR `10.0.0.0/16`, automatically generated default node security group |
| Default add-ons | Yangtse CNI, Everest, CoreDNS |

![CCE cluster settings showing the control nodes and VPC network configuration](./images/08-cce-cluster.png)

Once the cluster is **Running**, click **Create Node**. The demo adds **one** pay-per-use ECS instance with availability zone set to `Random`, flavor `c9.xlarge.4` (4 vCPUs, 16 GiB), `Huawei Cloud EulerOS 3.0`, and the `containerd` runtime. The example uses a 50 GiB system disk, a 100 GiB data disk, password login, and an automatically assigned private IP address. For the node's EIP, select **Do not use**.

After the node is created, go to **Cluster → Nodes** and confirm that the node is **Running** and **Schedulable** before creating the workload.

![CCE worker node flavor and containerd runtime](./images/09-cce-node.png)

### 4.2 Create the FastCRM workload

In `hhuang-fastcrm`, open **Workloads → Deployments → Create Workload** and create a stateless workload.

| Setting | Demo value |
| --- | --- |
| Workload, namespace, and replicas | `fastcrm-base`, `default`, `1` |
| Container name | `container-1` |
| Image and pull policy | Select `fastcrm-base:v1.1` from SWR and set the pull policy to **Always** |
| CPU request / limit | `0.25` cores / `0.50` cores |
| Memory request / limit | `256 MiB` / `512 MiB` |
| Advanced Settings → Upgrade | **Rolling upgrade** |

![CCE workload using the SWR image with the Always pull policy](./images/10-cce-image.png)

Under **Environment Variables → Add Variable**, verify the following variables. Each uses the **Custom** type in the demo.

| Variable | Demo value | Purpose |
| --- | --- | --- |
| `PAAS_APP_NAME` | `fastcrm-base` | Application name |
| `PAAS_NAMESPACE` | `default` | Workload namespace |
| `FASTCRM_DB` | `/app/fastcrm.sqlite` | Path to the demo SQLite database |
| `OPENAI_BASE_URL` | `https://api.z.ai/api/paas/v4` | Base URL for the OpenAI-compatible Z.AI API |
| `DEMO_MODE` | `true` | Enables demo sign-in and synthetic data |

![Workload environment variables for the demo database and model API endpoint](./images/11-cce-env.png)

In **Service Settings → Create Service**, create a **LoadBalancer** Service and select an ELB instance that matches the cluster VPC. The demo uses **TCP** for both the ELB listener and the Service, with the container port and Service port both set to `5006`. The container port must match the port FastCRM listens on, and the browser uses the port the ELB exposes. After saving, wait for the workload's Pod to become ready.

![TCP port 5006 configuration for the LoadBalancer Service](./images/12-cce-service.png)

### 4.3 Configure public access and verify the web app

1. Open the workload details and go to **Access Mode**. In the **LoadBalancer** Service row, click the ELB link.

   ![ELB link in the LoadBalancer row on the workload Access Mode page](./images/13a-elb-service-link.png)

2. In the **IPv4 EIP** section of the ELB **Summary** page, click **Bind** and bind a public EIP in the same region.

   ![Bind entry in the IPv4 EIP section of the ELB Summary page](./images/13b-elb-bind.png)

   ![ELB Summary page showing a bound public IPv4 EIP](./images/13-elb-eip.png)

3. Open `http://<ELB-public-EIP>:5006/login` in a browser, sign in, and check that the Sales Dashboard loads. This step verifies the path from the browser through the ELB to FastCRM.

### 4.4 Configure outbound internet access and test AI Assistant

When AI Assistant calls the model, requests go from the FastCRM Pod to Z.AI through a public NAT gateway. Prepare an available IPv4 EIP in the same region for the NAT SNAT rule. The browser still reaches the application through the EIP bound to the ELB.

1. In the CCE overview, check the cluster's VPC and the actual node subnet. The demo cluster uses the VPC network model with node subnet `subnet-3a35-tansj` (`192.168.0.0/24`).
2. Open **Networking → NAT Gateway → Public NAT Gateway → Buy Public NAT Gateway**. Select **AP-Singapore**, select the VPC and subnet that CCE uses, and choose the **Small** specification. The demo gateway is named `hhuang37`.
3. Once the gateway is ready, open **SNAT Rules → Add SNAT Rule**. Select **VPC** as the scenario and the CCE node subnet as the source, then select the EIP for outbound traffic. Confirm that the gateway and rule are both **Normal**. [CCE container internet access](https://support.huaweicloud.com/usermanual-cce/cce_10_0400.html)

   ![Public NAT gateway SNAT rule covering the CCE node subnet](./images/14-nat-snat.png)

Sign in to FastCRM over HTTPS or through a private endpoint and open `/byok`. Set **Provider** to **OpenAI**, set **Model** to `glm-5.3`, and enter a Z.AI standard API key that matches `OPENAI_BASE_URL`. Click **Save key**. When the page shows **Saved** and **Active key: OpenAI**, return to the Sales Dashboard. [Z.AI API quickstart](https://docs.z.ai/guides/overview/quick-start)

![BYOK page showing the saved OpenAI-compatible configuration and the glm-5.3 model](./images/15-byok.png)

Ask AI Assistant a natural-language question in the panel on the right, for example `What's in my pipeline right now?`. In the demo, the assistant returned the total number of deals, the total value, and a summary by stage, which can be checked against the dashboard on the same screen. To confirm the actual model and the outbound path, compare the backend model call records with the SNAT configuration.

![AI Assistant answering a sales pipeline question with a breakdown by stage](./images/16-ai-answer.png)

## 5. Configure CodeArts Pipeline

### 5.1 Create the pipeline and add three stages

In the `fastcrm-base` project, open **CICD → Pipeline → Create Pipeline**. Name it `fastcrm-pipeline`, choose **Repo** as the source and **Graphical** as the orchestration mode, then select repository `fastcrm-base` and default branch `main`. Continue, choose **Blank Template**, and confirm.

![Pipeline source set to the fastcrm-base repository and main branch](./images/17-pipeline-source.png)

Add the following three stages in order, with one task in each stage.

| Stage | Task | Configuration |
| --- | --- | --- |
| `Stage_1` | **Check → Check** | Use the project's `fastcrm-base` code check task. To create one, use a blank template and select `fastcrm-base` and `main`. Set the commit check mode to **Full** and the MR check mode to **Current Setting**. |
| `Stage_2` | **Build → Build** | Use the build task you verified manually in section 3. In the demo, it is `fastcrm-base-31730724`. Leave **Artifact Identifier** blank. |
| `Stage_3` | **Deploy → Kubernetes Release** | Select the existing `fastcrm-base` workload in CCE and release with an image upgrade. The task is labeled `Kubernetes发布` in the demo console. |

![Check, Build, and Kubernetes Release running in sequence across the three stages](./images/18-pipeline-stages.png)

In **Kubernetes Release**, enter the settings below. The image tag must match the tag that Build pushes to SWR.

| Setting | Demo value |
| --- | --- |
| Deployment user | Current user |
| Cluster type, region, and cluster | CCE, AP-Singapore, `hhuang-fastcrm` |
| Namespace, workload, and container | `default`, `fastcrm-base`, `container-1` |
| Deployment method, strategy, and timeout | Image upgrade, rolling deployment, 10 minutes |
| Image address | `swr.ap-southeast-3.myhuaweicloud.com/hhuang37/fastcrm-base:v1.1` |

![Kubernetes Release task pointing to the CCE workload and SWR image](./images/19-pipeline-deploy.png)

In SWR, open **My Images → fastcrm-base → Tags** and find **Image Pull Command** in the `v1.1` row. Copy the full image address that follows `docker pull`, including the `:v1.1` tag, and paste it into the release task's **Image Address** field.

![SWR v1.1 row with Image Pull Command highlighted](./images/07-swr-tag.png)

### 5.2 Configure triggers and run the pipeline manually

In the pipeline editor, open **Trigger Settings**. Select the `fastcrm-base` repository, enable **Code commit**, set the branch filter to **Include `main`**, and leave the path filter blank. **Merge request** and **Tag creation** are both disabled in the demo. Save and confirm that the trigger settings are active.

![Code commit trigger configured to include main](./images/20-pipeline-trigger.png)

Run the pipeline manually first to verify that all three stages complete in sequence. Demo run **#1** has execution type **Manual** and uses commit `f82d327e` on `main`. **Check**, **Build**, and **Kubernetes Release** all succeed.

![All three stages succeeded in the first manual pipeline run](./images/21-pipeline-manual.png)

## 6. Create the theme toggle requirement with CodeArts Agent

The following figure expands the **CodeArts Agent IDE** area of the overall architecture. In the same IDE, open a separate session for the product manager, the SE, and the developer, and hand off work using the work item IDs shown in the figure.

![Three-role handoff for the FastCRM theme toggle. The product manager creates an Epic, a Feature, and a Story. The SE creates a child Task from the Story. The developer reads the Task and its parent Story and opens an MR that references the Task.](./images/00-fastcrm-req-flow-en.svg)

[Open the three-role architecture diagram (HTML)](./images/00-fastcrm-req-flow-en.html)

To rehearse the flow, you can also have each of the three sessions load the demo skill and then give it its own role and input for this run. [Three-role skill demo](./fastcrm-req-flow-demo/SKILL.md)

The complete workflow shared by the PM, SE, developer, tester, and ops engineer is the [`/req-flow` skill](./req-flow/SKILL.md). Its `references/` folder holds the CodeArts CLI reference, configuration notes, and mock backend notes.

### 6.1 Product manager creates the Epic, Feature, and Story

The product manager can start with a single sentence of requirement: "When I review deals at night, can I switch between light and dark with one click and have it remember my last choice?" Select the `fastcrm-base` Scrum project in CodeArts Agent. Both prompts below are the full prompts used in the first demo, with the demo project's actual project ID and repository SSH URL. Review the work items the agent lists, then confirm creation.

**Chinese prompt**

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

The demo uses the English prompt. After creation, open the **CodeArts Req** requirement list, check the parent-child hierarchy and the initial status, and hand the actual Story ID to the SE.

| Type | Demo ID | Title | Parent |
| --- | --- | --- | --- |
| Epic | `#3753221` | Improve the FastCRM UI experience | — |
| Feature | `#3753222` | Dark/light theme toggle | `#3753221` |
| Story | `#3753223` | Add a theme toggle to the top bar and remember the choice | `#3753222` |

![CodeArts Req showing the Epic, Feature, and Story hierarchy with status New](./images/22-req-tree.png)

### 6.2 SE takes over the Story and creates a Task

In the same IDE, open a new SE session and open the `fastcrm-base` workspace. Working from Story `#3753223` handed over by the product manager, the SE reads the requirement and acceptance criteria from Req, then breaks it down technically against the code baseline from before the theme increment. When reproducing, fill in your own project ID and the Story ID returned in the previous step.

This change fits in a single child Task, "Implement dark/light theme switching and persist the preference". Put the three items below in the Task description.

| Scope | Technical actions and completion criteria |
| --- | --- |
| Top bar and business pages, `web/layout.py` | Add a theme switch to the shared layout and record the choice in `localStorage`. A click in the top bar takes effect immediately; refreshing or opening another business page restores the same theme, and text, cards, tables, and forms remain readable in dark mode. |
| Login page, `web_app.py` | The login page reuses the theme initialization. After signing out, the login page still applies the selected theme, and after signing in again the business pages keep using that choice. |
| Regression, `tests/test_access.py` and local pages | Run `pytest`, then check light mode, dark mode, refresh, navigation, and re-login on the key pages as described in section 7.3. |

**Chinese prompt**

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

The demo used the English prompt to add the child Task; at that point the workspace already contained the theme commit `be9e758`.

1. **Read the Story and draft the Task.** Send the prompt in the SE session. The agent reads Story `#3753223`, inspects the shared layout, the login page, and the tests, then prepares a Task draft for confirmation.

   ![Agent starting to read Story #3753223 and inspect the workspace in the SE session](./images/22a-se-read-story.png)

2. **Confirm the draft and create the Task.** After checking the draft's scope and completion criteria, confirm creation. In the demo, the agent checked for duplicates within the project and created child Task `#3753534`, returning the details entry point and four completion criteria.

   ![Agent returning the console path and four completion criteria for child Task #3753534](./images/22b-se-task-result.png)

3. **Check the work item hierarchy in Req.** Open **CodeArts Req → Work Items**, expand Story `#3753223` in the tree view, and confirm that child Task `#3753534` appears under it with status **New**.

   ![Req work item tree showing child Task #3753534 under Story #3753223 with status New](./images/22c-req-task-tree.png)

4. **Review the Task details and hand off.** Open the Task details, click **More** in **Description** to expand the full description, and check the changed files, implementation steps, and completion criteria. Confirm that **ParentId** is Story `#3753223`, then hand the Task ID to the developer.

   ![Task #3753534 details showing implementation steps and the ParentId field](./images/22d-req-task-detail.png)

## 7. Develop from a Task or Story through release and acceptance

### 7.1 Have the agent implement the change and open an MR

The developer opens a new session in the local `fastcrm-base` workspace. Replace `<WORK_ITEM_ID>` in the prompt with the Task ID handed over in section 6.2, and the agent reads the Task's scope and the parent Story's acceptance criteria. To develop directly from the Story, enter the Story ID instead. When reproducing, also substitute your own project ID and repository URL.

To submit the MR for this theme change, run the prompt below after importing the baseline code in section 2, while `main` does not yet contain the theme feature. When using the delivered demo repository, you can review the original MR as described in this section.

**Chinese prompt**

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

Once local verification passes, open the MR in **Repo → Merge Requests** and confirm that the target branch is `main`. If the agent only pushed the branch, create the MR manually here. Open **CodeArts Req Work Items to Associate** on the right side of the details page and select the work item actually used for this change. On the Task path, open the Task from the association panel and check in Req that the parent Story matches the one handed over by the SE. Merge into `main` after human review. [Associating work items in CodeArts Repo](https://support.huaweicloud.com/usermanual-codeartsrepo/codeartsrepo_03_0056.html)

**Original demo record**

The first demo developed directly from Story `#3753223`. The agent modified `web/layout.py`, `web_app.py`, and `tests/test_access.py`, added a theme switch to the top bar, and stored the choice in `localStorage` under `crmTheme`. The agent reported **14 passed, 1 warning** for the local `pytest` run and pushed commit `be9e758`. The original MR `!1` had source branch `feature/theme-toggle-3753223` and target branch `main`, and was merged manually after review.

![Agent reporting test results, the theme commit, the branch push, and the MR from the Story-based run](./images/23-agent-result.png)

![The original demo MR !1 in CodeArts Repo with its source and target branches](./images/24-mr.png)

### 7.2 Verify the triggered run and the image deployment

Return to **CICD → Pipeline → Execution History**. Demo run **#2** shows **Push**, branch `main`, and commit `022d6013`, and the commit message corresponds to the merge of the theme branch. It matches the code commit trigger configured in section 5. Open the run details, verify that **Check → Build → Kubernetes Release** all succeeded, and confirm that Build used the merged commit.

![Execution history showing the second pipeline run triggered by a push to main](./images/25-pipeline-push.png)

![Check, Build, and Kubernetes Release succeeded in the second pipeline run](./images/26-pipeline-result.png)

This build and release reuse the `v1.1` tag. The demo then goes to **CCE → Workloads → fastcrm-base → More → Redeploy** so the new Pod pulls the image under the **Always** pull policy. The `1/2` in the screenshot is the state while old and new Pods are being swapped. Wait until the new Pod is ready and the old Pod has exited, then confirm that the workload returns to `1/1`.

![Redeploy option in the CCE workload's More menu](./images/27-cce-redeploy.png)

![Rolling replacement with the new Pod running and the old Pod terminating](./images/27a-cce-rollout.png)

To check the deployed version, compare the image digest in the Build push record with the new Pod's `imageID`. If the SQLite and BYOK data are stored inside the container, check after the Pod is replaced whether the demo data and the key need to be initialized or entered again.

### 7.3 Verify the light and dark themes

Open FastCRM through the entry point configured in section 4. The screenshots show the signed-in Dashboard in both light and dark mode, with the top-bar button switching between a moon and a sun icon depending on the current theme. Continue checking the following behaviors against the Story's acceptance criteria.

1. Click the top-bar button and confirm that the page changes theme immediately.
2. Refresh, navigate to business pages, sign out, and sign in again. Check whether the theme choice persists.
3. Check Dashboard, Deals, Leads, Tasks, Contacts, Organizations, AI Assistant, and the login page. Verify that text, cards, tables, and forms are readable and that light mode still looks the way it did before.

**Light theme**

![FastCRM Dashboard in light mode with a moon icon in the top bar](./images/28-theme-light.png)

**Dark theme**

![FastCRM Dashboard in dark mode with a sun icon in the top bar](./images/29-theme-dark.png)

## References

- [Huawei Cloud CodeArts best practice](https://huaweicloud.csdn.net/69d1044a54b52172bc66f031.html)
- [FastCRM Telegram task notifications | `/req-flow` from requirement to release](./telegram/README.zh-CN.md) (zh-CN)
- [`/req-flow` skill files](./req-flow/SKILL.md): the full skill installed in CodeArts, with the CLI reference, configuration notes and mock backend notes under `references/`
