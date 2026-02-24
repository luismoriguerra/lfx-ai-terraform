# lfx-ai Terraform (Dev)

Terraform-based deployment of the lfx-ai AgentOS application to AWS ECS Fargate.

> **Note:** This directory lives alongside the `lfx-ai` submodule as a sibling under `submodules/`. It references `../lfx-ai/` for the Dockerfile, build context, and app secrets.

## Architecture

| Component               | AWS Service       | Details                                        |
| ----------------------- | ----------------- | ---------------------------------------------- |
| Container orchestration | ECS Fargate       | 2 vCPU, 4 GB memory, `linux/amd64`             |
| Container registry      | ECR               | `lfx-ai-dev-agent-os`                          |
| Database                | RDS PostgreSQL 16 | `db.t3.medium`, pgvector extension             |
| Load balancer           | ALB               | Internet-facing, HTTP on port 80               |
| Networking              | VPC               | Public + private subnets, no NAT gateway (dev) |
| Secrets                 | Inline env vars   | Passed directly in task definition (dev mode)  |
| Logs                    | CloudWatch        | Log group `/ecs/lfx-ai-dev`, 14-day retention  |

## Prerequisites

- [Terraform CLI](https://developer.hashicorp.com/terraform/downloads) >= 1.5.0
- [AWS CLI](https://aws.amazon.com/cli/) v2
- [Docker Desktop](https://www.docker.com/products/docker-desktop/) with `buildx` support
- Valid AWS credentials in `~/.aws/credentials` (us-east-2 region)
- The sibling `lfx-ai` submodule checked out at `../lfx-ai/` (contains Dockerfile and app source)
- App secrets populated in `../lfx-ai/.env`

## First-Time Setup

```bash
cd submodules/lfx-ai-terraform

# 1. Initialize Terraform
make init

# 2. Preview what will be created
make plan

# 3. Create all infrastructure, build image, and deploy
make deploy

# 4. Run database migrations (required before the app works)
make migrate

# 5. Verify the deployment
make url
```

> **Important:** On first deploy, migrations must run before the app can start.
> The ECS service will cycle tasks until the database schema exists.
> After `make migrate` completes, the next task that starts will succeed.

## Common Operations

### Deploy App Code Changes

When you modify Python code in `../lfx-ai/`:

```bash
make deploy
```

This runs `terraform apply`, rebuilds the Docker image for `linux/amd64`, pushes to ECR, and triggers a rolling ECS deployment.

If your changes include new database migrations:

```bash
make deploy
make migrate
```

### Rotate a Credential

1. Update the value in `../lfx-ai/.env`
2. Apply the change and restart:

```bash
make apply
```

Then force the service to pick up the new task definition:

```bash
make deploy
```

Or restart without rebuilding the image:

```bash
source ./load-env.sh && aws ecs update-service \
  --cluster lfx-ai-dev-cluster \
  --service lfx-ai-dev-service \
  --force-new-deployment \
  --region us-east-2
```

### View Logs

```bash
make logs
```

### Tear Down Everything

```bash
make destroy
```

This removes all AWS resources created by Terraform.

## Command Reference

| Command        | Description                                  |
| -------------- | -------------------------------------------- |
| `make init`    | Initialize Terraform (run once)              |
| `make plan`    | Preview infrastructure changes               |
| `make apply`   | Create/update infrastructure only            |
| `make build`   | Build Docker image and push to ECR           |
| `make deploy`  | Full deploy: apply + build + restart ECS     |
| `make migrate` | Run database migrations via one-off ECS task |
| `make logs`    | Tail CloudWatch logs (last 10 minutes)       |
| `make url`     | Print the public API docs URL                |
| `make destroy` | Tear down all resources                      |

## How Credentials Work

The deployment reads from two `.env` files via `load-env.sh`:

| File               | Purpose                                      |
| ------------------ | -------------------------------------------- |
| `<repo-root>/.env` | AWS region and general config                |
| `../lfx-ai/.env`   | App secrets (Snowflake, OpenAI, Auth0, etc.) |

AWS credentials for Terraform and AWS CLI come from `~/.aws/credentials`, **not** from `.env` files. The `load-env.sh` script explicitly skips `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, and `AWS_SESSION_TOKEN` to avoid overriding your credentials file.

Pre-existing IAM roles are used instead of creating new ones (PowerUser restriction):

- Execution role: `ecsTaskExecutionRole` (configured in `terraform.tfvars`)
- Task role: `ecsTaskRoleForExec` (configured in `terraform.tfvars`)

## File Structure

```
lfx-ai-terraform/
├── main.tf             # Providers, backend, locals
├── variables.tf        # All input variables (including secrets)
├── terraform.tfvars    # Non-sensitive default values
├── vpc.tf              # VPC, subnets, internet gateway, route tables
├── sg.tf               # Security groups (ALB, ECS, RDS)
├── ecr.tf              # Container registry
├── rds.tf              # PostgreSQL database
├── iam.tf              # Conditional IAM roles
├── secrets.tf          # Secrets Manager (for DB credentials)
├── logs.tf             # CloudWatch log group
├── alb.tf              # Application load balancer + target group
├── ecs.tf              # ECS cluster, task definition, service
├── outputs.tf          # Exported values (URL, ARNs, etc.)
├── Makefile            # Operational commands
├── load-env.sh         # Environment variable loader
├── .gitignore          # Excludes state, plans, .terraform/
└── README.md           # This file
```

## Known Issues

### Migration `0a8dd925fd58` fails on fresh databases

The third `data_copilot` migration creates an index on `ai."data-copilot-sessions"`, a table that the Agno framework creates at runtime (not via migrations). Since Alembic runs all migrations in a single transaction, this failure rolls back the preceding migrations too.

**Workaround:** On a fresh database, run migrations up to a specific revision first:

```bash
source ./load-env.sh
CLUSTER=$(terraform output -raw ecs_cluster_name)
TASK_DEF=$(terraform output -raw ecs_task_definition)
SUBNETS=$(terraform output -raw public_subnets)
SG=$(terraform output -raw ecs_security_group_id)

# Run data_copilot migrations up to the last working revision
aws ecs run-task \
  --cluster "$CLUSTER" \
  --task-definition "$TASK_DEF" \
  --launch-type FARGATE \
  --network-configuration "awsvpcConfiguration={subnets=[$SUBNETS],securityGroups=[$SG],assignPublicIp=ENABLED}" \
  --overrides '{"containerOverrides":[{"name":"lfx-ai-dev-agent-os","command":["alembic","--config","projects/data_copilot/db/migrations/alembic.ini","upgrade","971d31065ea0"]}]}' \
  --region us-east-2

# Then run the remaining project migrations
aws ecs run-task \
  --cluster "$CLUSTER" \
  --task-definition "$TASK_DEF" \
  --launch-type FARGATE \
  --network-configuration "awsvpcConfiguration={subnets=[$SUBNETS],securityGroups=[$SG],assignPublicIp=ENABLED}" \
  --overrides '{"containerOverrides":[{"name":"lfx-ai-dev-agent-os","command":["bash","-c","./lfai db migrate member_onboarding && ./lfai db migrate sales_lead_generation && ./lfai db migrate evals"]}]}' \
  --region us-east-2
```

After the app starts once and creates the sessions table, the full `make migrate` will work for future migrations.

## Production Considerations

This is a **dev-only** deployment. For production, address the following:

- **Secrets:** Move from inline env vars to Secrets Manager references (requires `secretsmanager:GetSecretValue` on the execution role)
- **HTTPS:** Add an ACM certificate and HTTPS listener on the ALB
- **Networking:** Use a NAT gateway or VPC endpoints instead of public subnets for ECS tasks
- **State:** Move Terraform state from local to S3 + DynamoDB remote backend
- **Database:** Enable Multi-AZ, increase instance size, enable automated backups
- **Scaling:** Add ECS auto-scaling policies
- **CI/CD:** Automate deployments via GitHub Actions or similar
