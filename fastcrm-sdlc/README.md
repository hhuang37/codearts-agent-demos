# Build and Deliver FastCRM from Scratch with CodeArts

> Language: **English** ｜ [简体中文](README.zh-CN.md)

![FastCRM delivery and runtime architecture. CodeArts Pipeline builds an image and deploys it to CCE. The browser connects through ELB and an EIP. FastCRM calls Z.AI through a public NAT gateway.](./images/00-fastcrm-architecture-en.png)

First run FastCRM locally, import the code into CodeArts Repo, then build the image and deploy the baseline manually on Cloud Container Engine (CCE). Once the baseline is running, use CodeArts Agent to create work items for a light and dark theme toggle, implement the change, and open a merge request (MR). CodeArts Pipeline delivers the update after the change is merged.

All cloud resources in the demo are in **AP-Singapore (`ap-southeast-3`)**. The project, repository, and workload are each named `fastcrm-base`. The repository's default branch is `main`. If you reproduce the demo in a separate project, use its project ID, repository SSH URL, SWR organization, and public IP address.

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

The demo repository is `hhuang37/fastcrm-base`. Its baseline is FastCRM 0.1.1 from upstream commit `b2f9a42`. Clone the repository and open it locally. If you already have a clone, open that directory. [Demo repository](https://github.com/hhuang37/fastcrm-base) · [Upstream baseline](https://github.com/predictivelabsai/FastCRM/commit/b2f9a42)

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

2. In the project, go to **Code → Repo → Create Repository**. Choose **Custom** and name the repository `fastcrm-base`. The demo selects **Generate README**, which creates an initial commit on `master`.

   ![Create Repository option in CodeArts Repo](./images/03c-repo-entry.png)

   ![Selecting Custom to create the repository](./images/03d-repo-custom.png)

   ![Repository name fastcrm-base with Generate README selected](./images/03e-repo-init.png)

3. On the repository's **Code** page, open the branch menu and click **Create Branch**. Create `main` from `master`. Go to **Settings → Repository Management → Repository Settings**, set **Default Branch** to `main`, and click **Submit**. Verify the change in the branch list.

   ![Create Branch option in the repository branch menu](./images/04a-branch-menu.png)

   ![Creating main from master](./images/04b-create-main.png)

   ![Setting the repository default branch to main](./images/04-default-branch.png)

4. Copy the SSH URL from **Clone / Download**. Go to **Set SSH Keys → Add SSH Key** to register your local SSH **public key**. Confirm that your account has permission to push to the repository.

   ![Set SSH Keys option in CodeArts Repo](./images/04c-ssh-keys-entry.png)

   ![Add SSH Key option and a registered public key in account settings](./images/04d-add-ssh-key.png)

### 2.3 Push the baseline with CodeArts Agent

Open the local `fastcrm-base` workspace in CodeArts Agent and fill in the repository details in the prompt below. The GitHub clone and the README-initialized `main` branch in CodeArts have separate histories. Merge the remote initialization commit into your local branch before pushing.

```text
Push fastcrm-base from the current workspace to the main branch in CodeArts Repo.
Use <SSH URL copied from CodeArts Repo> as the repository SSH URL and <repository ID> as the repository ID.
Keep origin pointing to GitHub and configure codearts as the remote for CodeArts Repo.
Use the local SSH credentials already configured. Check remote main first. If it has an initial commit,
preserve both commit histories and the existing project source when merging, then push.
Report the target branch and commit hash. Verify that the local and remote branches point to the same commit.
```

Return to **Repo → Code**, select `main`, and check that the FastCRM files appear in the file tree. In the demo, local and remote `main` both point to `f82d327` after the import. The build task uses this repository and branch.

![FastCRM baseline source files on main in CodeArts Repo](./images/05-repo-source.png)

## 3. Build the container image manually in CodeArts Build

### 3.1 Create an SWR organization

In the Huawei Cloud console, switch to **AP-Singapore** and open **Software Repository for Container (SWR) → Organizations → Create Organization**. The demo uses `hhuang37` as the organization name. Select that organization later when you configure the build task. [Huawei Cloud console](https://console.huaweicloud.com/)

### 3.2 Configure and run the build task

In the `fastcrm-base` project, open **CICD → Build → Tasks → Create Task**. Select **Repo** as the source, `fastcrm-base` as the repository, and `main` as the default branch. Choose **Blank Template**. The demo task is `fastcrm-base-31730724`. Record the name of your task so you can reference it from the pipeline.

Open **Build Actions → GUI**, select **Default Pools** for the build host, and select the **DEFAULT** configuration. Add **Build Image and Push to SWR** and enter the settings below.

| Setting | Demo value |
| --- | --- |
| Image repository and authorized user | `SWR`, `Current` |
| Push region and organization | `AP-Singapore`, `hhuang37` |
| Image name and tag | `fastcrm-base`, `v1.1` |
| Working directory and Dockerfile path | `.`, `./Dockerfile` |

![Build Image and Push to SWR settings for region, organization, image, and Dockerfile](./images/06-build-swr.png)

Confirm that `Dockerfile` is at the repository root on `main`, then click **Save and Execute**. After the build succeeds, open **SWR → My Images → fastcrm-base → Tags** and confirm that `v1.1` is listed. Copy the full image address from the pull command for use in CCE and the release task.

```text
swr.ap-southeast-3.myhuaweicloud.com/hhuang37/fastcrm-base:v1.1
```

![SWR Tags page showing v1.1 and its image pull command](./images/07-swr-tag.png)

## 4. Deploy and verify the baseline in CCE

### 4.1 Create the cluster and a worker node

In **AP-Singapore**, open **Cloud Container Engine (CCE) → Clusters → Buy Cluster**. The table shows the demo configuration. Choose a compatible Kubernetes version from the options available in the console.

| Setting | Demo value |
| --- | --- |
| Cluster | `hhuang-fastcrm`, CCE Standard, pay-per-use billing |
| Version and size | Kubernetes `v1.36`, x86, up to 50 worker nodes, three control nodes for high availability |
| VPC and node subnet | `vpc-tansj-demo` (`192.168.0.0/16`), `subnet-3a35-tansj` (`192.168.0.0/24`) |
| Networking | VPC network model, container CIDR `10.0.0.0/16`, automatically generated default node security group |
| Default add-ons | Yangtse CNI, Everest, CoreDNS |

![CCE cluster settings showing the control nodes and VPC network configuration](./images/08-cce-cluster.png)

Once the cluster is **Running**, click **Create Node**. The demo adds **one** pay-per-use ECS instance with availability zone set to `Random`, flavor `c9.xlarge.4` (4 vCPUs, 16 GiB), `Huawei Cloud EulerOS 3.0`, and the `containerd` runtime. Use a 50 GiB system disk, a 100 GiB data disk, password login, and an automatically assigned private IP address. For the node's EIP, select **Do not use**.

In **Cluster → Nodes**, confirm that the node is **Running** and **Schedulable** before creating the workload.

![CCE worker node flavor and containerd runtime](./images/09-cce-node.png)

### 4.2 Create the FastCRM workload

In `hhuang-fastcrm`, go to **Workloads → Deployments → Create Workload** and create a stateless workload.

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

In **Service Settings → Create Service**, create a **LoadBalancer** Service and select an Elastic Load Balance (ELB) instance in the cluster's VPC. The demo uses **TCP** for both the ELB listener and the Service, with the container port and Service port both set to `5006`. The container port must match the port FastCRM listens on. Browsers use the port exposed by the ELB listener. Save and wait for the workload's Pod to become ready.

![TCP port 5006 configuration for the LoadBalancer Service](./images/12-cce-service.png)

### 4.3 Expose the web app and verify access

1. Open the workload details and go to **Access Mode**. Follow the ELB link in the **LoadBalancer** Service row.
2. In the **IPv4 EIP** section of the ELB **Summary** page, click **Bind** and select an elastic IP address (EIP) in the same region.
3. Open `http://<ELB-public-EIP>:5006/login` in a browser, sign in, and check that the Sales Dashboard loads. This verifies the path from the browser through the ELB to FastCRM.

![ELB Summary page showing a bound public IPv4 EIP](./images/13-elb-eip.png)

### 4.4 Configure outbound internet access and test AI Assistant

AI Assistant sends model requests from the FastCRM Pod to Z.AI through a public NAT gateway. Use an available IPv4 EIP in the same region for the NAT gateway's SNAT rule. The browser continues to reach FastCRM using the EIP bound to the ELB.

1. In the CCE overview, check the VPC and subnet used by the worker node. The demo cluster uses the VPC network model and the node subnet `subnet-3a35-tansj` (`192.168.0.0/24`).
2. Open **Networking → NAT Gateway → Public NAT Gateway → Buy Public NAT Gateway**. Select **AP-Singapore**, the VPC and subnet used by CCE, and the **Small** specification. The demo gateway is named `hhuang37`.
3. Once the gateway is ready, open **SNAT Rules → Add SNAT Rule**. Select **VPC**, choose the CCE node subnet as the source, and select the EIP for outbound traffic. Confirm that the gateway and rule are both **Normal**. [CCE container internet access](https://support.huaweicloud.com/usermanual-cce/cce_10_0400.html)

![Public NAT gateway SNAT rule covering the CCE node subnet](./images/14-nat-snat.png)

Sign in to FastCRM over HTTPS or through a private endpoint and open `/byok`. Set **Provider** to **OpenAI** and **Model** to `glm-5.3`. Enter a Z.AI API key for the standard API at `OPENAI_BASE_URL`, then click **Save key**. When the page shows **Saved** and **Active key: OpenAI**, return to the Sales Dashboard. [Z.AI API quickstart](https://docs.z.ai/guides/overview/quick-start)

![BYOK page showing the saved OpenAI-compatible provider and glm-5.3 model](./images/15-byok.png)

Ask AI Assistant a natural-language question such as `What's in my pipeline right now?`. In the demo, the response includes the number and value of deals and a breakdown by stage. Compare the results with the dashboard. To confirm which model handled the request and which outbound path it used, check the backend model call records and SNAT configuration.

![AI Assistant answering a sales pipeline question with a breakdown by stage](./images/16-ai-answer.png)

## 5. Configure CodeArts Pipeline

### 5.1 Create the pipeline and add three stages

In the `fastcrm-base` project, open **CICD → Pipeline → Create Pipeline**. Name it `fastcrm-pipeline`, choose **Repo** as the source and **Graphical** as the orchestration mode, then select repository `fastcrm-base` and default branch `main`. Continue, choose **Blank Template**, and confirm.

![Pipeline source set to the fastcrm-base repository and main branch](./images/17-pipeline-source.png)

Add the following stages in order, with one task in each stage. The Kubernetes Release task is labeled `Kubernetes发布` in the demo console.

| Stage | Task | Configuration |
| --- | --- | --- |
| `Stage_1` | **Check → Check** | Use the project's `fastcrm-base` code check task. To create one, use a blank template and select `fastcrm-base` and `main`. Set the commit check mode to **Full** and the MR check mode to **Current Setting**. |
| `Stage_2` | **Build → Build** | Use the build task you verified manually in section 3. In the demo, it is `fastcrm-base-31730724`. Leave **Artifact Identifier** blank. |
| `Stage_3` | **Deploy → Kubernetes Release** | Select the existing `fastcrm-base` workload in CCE and use an image upgrade to deploy. |

![Pipeline stages running Check, Build, and Kubernetes Release in order](./images/18-pipeline-stages.png)

In the **Kubernetes Release** task, enter the settings below. Use the same image tag that Build pushes to SWR.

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

In the pipeline editor, open **Trigger Settings** and select the `fastcrm-base` repository. Enable **Code commit**, set the branch filter to **Include `main`**, and leave the path filter blank. **Merge request** and **Tag creation** are both disabled in the demo. Save and confirm that the trigger settings are active.

![Code commit trigger configured to include main](./images/20-pipeline-trigger.png)

Run the pipeline manually to verify that all three stages complete in sequence. Demo run **#1** is labeled **Manual** and uses commit `f82d327e` on `main`. **Check**, **Build**, and **Kubernetes Release** all succeed.

![All three stages succeeded in the first manual pipeline run](./images/21-pipeline-manual.png)

## 6. Create theme toggle work items with CodeArts Agent

Select the `fastcrm-base` Scrum project in CodeArts Agent and submit the prompt below. It uses the demo's actual project ID and repository SSH URL. Review the proposed work items before confirming creation.

### Prompt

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

After the agent creates the work items, open the work item list in **CodeArts Req**. Check the parent-child hierarchy and confirm that all three items are **New**. Use the Story ID returned for your project in the next step.

| Type | Demo ID | Title | Parent |
| --- | --- | --- | --- |
| Epic | `#3753221` | Improve the FastCRM UI experience | — |
| Feature | `#3753222` | Dark/light theme toggle | `#3753221` |
| Story | `#3753223` | Add a theme toggle to the top bar and remember the choice | `#3753222` |

![CodeArts Req showing the Epic, Feature, and Story hierarchy with status New](./images/22-req-tree.png)

## 7. Implement, release, and verify the Story

### 7.1 Implement the change and open a merge request

In the local `fastcrm-base` workspace, start a new CodeArts Agent session and submit the prompt below. It uses the demo's project ID, repository SSH URL, and work item IDs.

**Prompt**

```text
You are working in the CodeArts project "fastcrm-base" (project_id 6dd86f9d0ca445f5815727acccca48b6) and the repository "fastcrm-base" (SSH: git@codehub.devcloud.ap-southeast-3.huaweicloud.com:6dd86f9d0ca445f5815727acccca48b6/fastcrm-base.git).

Task: implement Story #3753223 "Add a theme toggle to the top bar and remember the choice" (parent Feature #3753222, Epic #3753221). Read the full description and acceptance criteria from CodeArts Req before you start.

Requirements:
- Implement only in the fastcrm-base repository. Do not create a new repository or pipeline, and do not copy code from another repository.
- Create a branch from main: feature/theme-toggle-3753223. Include #3753223 in the commit message.
- Run pytest after the change and report the result.
- Push the branch and create a merge request to main. Do not commit directly to main, and do not merge.
- If you cannot create the merge request, push the branch and give me the MR link.
- Before editing, give me an implementation plan of no more than 8 lines.
```

In the demo, the agent updates `web/layout.py`, `web_app.py`, and `tests/test_access.py`. It adds a theme toggle to the top bar and stores the user's choice in `localStorage` under `crmTheme`. The agent reports **14 passed, 1 warning** from its local `pytest` run and pushes commit `be9e758`.

![Agent reporting test results, the theme commit, the branch push, and the merge request](./images/23-agent-result.png)

In **Repo → Merge Requests**, open `!1` and confirm that the source branch is `feature/theme-toggle-3753223` and the target branch is `main`. If the agent only pushed the branch, create the merge request from this page. Review the change and merge it into `main`.

![Open CodeArts merge request showing its source and target branches](./images/24-mr.png)

### 7.2 Verify the triggered pipeline run and the deployed image

Return to **CICD → Pipeline → Execution History**. Demo run **#2** has execution type **Push**, branch `main`, and commit `022d6013`. The commit message shows that the theme branch was merged. This matches the code commit trigger configured in section 5. Open the run details and verify that **Check → Build → Kubernetes Release** all succeeded and that Build used the merge commit.

![Execution history showing that a push to main triggered the second pipeline run](./images/25-pipeline-push.png)

![Check, Build, and Kubernetes Release succeeded in the second pipeline run](./images/26-pipeline-result.png)

The build and release tasks reuse the `v1.1` tag. After the pipeline completes, the demo goes to **CCE → Workloads → fastcrm-base → More → Redeploy** so the new Pod pulls the image under the **Always** policy. The screenshot shows `1/2` while the Pods are being replaced. Wait for the new Pod to become ready and the old one to exit, then confirm that the workload returns to `1/1`.

![Redeploy option in the CCE workload's More menu](./images/27-cce-redeploy.png)

![Rolling replacement with the new Pod running and the old Pod terminating](./images/27a-cce-rollout.png)

To verify the deployed image, compare the digest in the Build push record with the new Pod's `imageID`. If the SQLite and BYOK data are stored inside the container, check whether you need to initialize the demo data or enter the API key again after the Pod is replaced.

### 7.3 Verify the light and dark themes

Open FastCRM through the endpoint configured in section 4. The screenshots show the signed-in Dashboard in both themes, with a moon or sun icon on the top-bar toggle. Check the following behaviors against the Story's acceptance criteria.

1. Click the toggle and verify that the page changes theme immediately.
2. Refresh, navigate to other pages, then sign out and back in. Check that your theme choice persists.
3. Check Dashboard, Deals, Leads, Tasks, Contacts, Organizations, AI Assistant, and the login page. Verify that text, cards, tables, and forms are readable and that the light theme matches the original appearance.

**Light theme**

![FastCRM Dashboard in light mode with a moon icon in the top bar](./images/28-theme-light.png)

**Dark theme**

![FastCRM Dashboard in dark mode with a sun icon in the top bar](./images/29-theme-dark.png)

## References

- [Agentic DevOps Best Practice with Huawei Cloud CodeArts Agent and CodeArts Pipeline](https://huaweicloud.csdn.net/69d1044a54b52172bc66f031.html)
