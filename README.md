# A Minecraft Server on AWS ECS - Infrastructure as Code

Automated provisioning and deployment of a Minecraft Java Edition server on AWS using Terraform and Docker. The server runs as a Fargate container
on ECS, with world data persisted to an EFS volume so that nothing is lost across restarts.

---

## Background

### What will we do?

This project automates the full deployment of a Minecraft Java Edition server on AWS, no manual console clicks are required after the initial 
credential setup. The previous manual deployment (EC2 + systemd) worked but had two main problems: it required hand-running commands over SSH, and the server did not shut down
gracefully. This automated setup fixes both of these problems.

### How will we do it?

- **Terraform** provisions all AWS infrastructure: networking, ECS cluster, ECS task definition, ECS service, and EFS file system.
- **Docker** (via the [`itzg/minecraft-server`](https://github.com/itzg/docker-minecraft-server) image) runs the Minecraft server inside a Fargate container.
- **EFS** (Elastic File System) stores `/data` - Minecraft's world files, server properties, and other persistent data - outside the container so it survives redeployment.
- **ECS Service** keeps `desired_count = 1`, meaning that ECS automatically restarts the server if it ever stops.
- **Graceful Shutdown** is handled by setting `stopTimeout = 120` on the container.

---

## Requirements

### Tools 

| Tool | Version | Install |
| --- | --- | --- |
| [Terraform](https://developer.hashicorp.com/terraform/install) | >= 1.5 | `brew install terraform` or download from HashiCorp |
| [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html) | >= 2.0 | `brew install awscli` or download from AWS |
| [nmap](https://nmap.org/download.html) | Any | `brew install nmap` / `sudo apt install nmap` |

Verify your installations:

```bash
terraform --version
aws --version
nmap --version
```

### AWS Credentials

This project uses an **AWS Academy Learner Lab**. Credentials are temporary and must be refreshed in each session.

1. Open your AWS Learner Lab.
2. Click **Start Lab** and wait for the status indicator to turn green
3. Click **AWS Details** -> **Show** next to "AWS CLI".
4. Copy the three exported variables and paste them into your terminal.

```bash
export AWS_ACCESS_KEY_ID="ASIA..."
export AWS_SECRET_ACCESS_KEY="..."
export AWS_SESSION_TOKEN="..."
export AWS_DEFAULT_REGION="us-east-1"
```

> **Note:** These credentials will expire when the lab session ends and will need to be re-exported.

---

## Pipeline Diagram

```
Local Machine
1. Export AWS credentials from Learner Lab
2. Run scripts/deploy.sh
    │
    ▼ 
terraform init -> terraform apply
    │
    ▼  provisions

AWS (us-east-1)

Default VPC
    - Security Group (minecraft-ecs-sg)
        inbound: TCP 25565 from 0.0.0.0/0
        outbound: all
    - Security Group (minecraft-efs-sg)
        inbound: TCP 2049 (NFS) from minecraft-ecs-sg
    - EFS File System <-- stores /data (world, config)
        mount targets (one per subnet)
    - ECS Cluster (minecraft-cluster)
        - ECS Service (desired_count=1, auto-restarts)
            - Fargate Task
                - Container: itzg/minecraft-server
                    Port 25565 exposed
                    /data -> EFS mount
                    public IP assigned
```
---

## Deployment Steps
### 1. Clone the Repository

```bash
git clone https://github.com/coffeeluvrgwen/minecraft-iac.git
cd minecraft-iac
```

### 2. Export your AWS credentials

Paste the credentials from AWS Academy:

```bash
export AWS_ACCESS_KEY_ID="ASIA..."
export AWS_SECRET_ACCESS_KEY="..."
export AWS_SESSION_TOKEN="..."
export AWS_DEFAULT_REGION="us-east-1"
```

### 3. Make the scripts executable

```bash
chmod +x scripts/*.sh
```

### 4. Deploy

```bash
bash scripts/deploy.sh
```

This script will:
- Run `terraform init` to download the AWS provider
- Run `terraform apply` to create all AWS resources
- Wait for the ECS task to reach `RUNNING` state
- Print the server's public IP address

### 5. Verify the server is reachable

Once `deploy.sh` prints the public IP, wait about 60 seconds for the 
Minecraft server process to finish booting, then run:

```bash
nmap -sV -Pn -p T:25565 <PUBLIC_IP>
```

A successful response will look like:

```
PORT    STATE SERVICE   VERSION
25565/tcp open minecraft Minecraft 26.x (Protocol: ...)
```

### 6. Tear down (when done)

```bash
bash scripts/destroy.sh
```

---

## Connecting to the Minecraft Server

From the **Minecraft Launcher:**

1. Launch **Minecraft Java Edition**.
2. Click **Multiplayer** -> **Direct Connection**.
3. Enter the public IP printed by `deploy.sh`
4. Click **Done**

## How Auto-Restart Works

The ECS Service is configured with `desired_count = 1`. If the container stops
for any reason, ECS automatically launches a replacement task within seconds,
replacing the need for `systemd` from the manual setup.

---

## Resources & Sources

- [`itzg/minecraft-server` Docker image](https://github.com/itzg/docker-minecraft-server) — Docker image used to run the Minecraft server
- [Terraform AWS ECS documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_service)
- [Terraform AWS EFS documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/efs_file_system)
- [AWS Fargate documentation](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/AWS_Fargate.html)
- [AWS EFS with ECS Fargate](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/efs-volumes.html)
- [Minecraft Wiki: Server setup](https://minecraft.wiki/w/Tutorials/Setting_up_a_server)
- [AWS CLI: ecs list-tasks](https://docs.aws.amazon.com/cli/latest/reference/ecs/list-tasks.html)
