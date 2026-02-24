# Non-sensitive defaults for dev environment.
# Secrets are passed via TF_VAR_* environment variables from the Makefile.

project     = "lfx-ai"
environment = "dev"
region      = "us-east-2"

vpc_cidr          = "10.0.0.0/16"
db_instance_class = "db.t3.medium"
db_name           = "ai"
db_username       = "ai"

ecs_cpu        = 2048
ecs_memory     = 4096
container_port = 7777
desired_count  = 1

# Use existing IAM roles (PowerUser SSO cannot create IAM roles)
ecs_execution_role_arn = "arn:aws:iam::395594542180:role/ecsTaskExecutionRole"
ecs_task_role_arn      = "arn:aws:iam::395594542180:role/ecsTaskRoleForExec"

# Skip NAT gateway (account limit reached); ECS uses public subnets instead
use_nat_gateway = false
