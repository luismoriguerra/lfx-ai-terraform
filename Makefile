# =============================================================================
# lfx-ai AWS Deployment Makefile
#
# Sources AWS credentials from root .env and app secrets from lfx-ai .env
# via load-env.sh, then runs Terraform commands.
#
# Usage:
#   make init      - Initialize Terraform
#   make plan      - Preview infrastructure changes
#   make apply     - Create/update infrastructure
#   make destroy   - Tear down all resources
#   make build     - Build Docker image and push to ECR
#   make deploy    - Full deploy: apply + build + redeploy ECS
#   make migrate   - Run database migrations via ECS task
#   make logs      - Tail CloudWatch logs
#   make url       - Print the public /docs URL
# =============================================================================

SHELL := /bin/bash
REGION := us-east-2

# =============================================================================
# Terraform commands
# =============================================================================

.PHONY: init plan apply destroy deploy build migrate logs url

init:
	terraform init

plan:
	@source ./load-env.sh && terraform plan -var-file=terraform.tfvars

apply:
	@source ./load-env.sh && terraform apply -var-file=terraform.tfvars -auto-approve

destroy:
	@source ./load-env.sh && terraform destroy -var-file=terraform.tfvars -auto-approve

# =============================================================================
# Docker build & push
# =============================================================================

build:
	@source ./load-env.sh && \
		ECR_URL=$$(terraform output -raw ecr_repository_url) && \
		ACCOUNT_ID=$$(echo $$ECR_URL | cut -d. -f1) && \
		aws ecr get-login-password --region $(REGION) | docker login --username AWS --password-stdin $$ACCOUNT_ID.dkr.ecr.$(REGION).amazonaws.com && \
		docker buildx build --platform linux/amd64 -t $$ECR_URL:latest -f ../lfx-ai/Dockerfile ../lfx-ai && \
		docker push $$ECR_URL:latest && \
		echo "Image pushed: $$ECR_URL:latest"

# =============================================================================
# Full deploy: infra + build + redeploy
# =============================================================================

deploy: apply build
	@source ./load-env.sh && \
		CLUSTER=$$(terraform output -raw ecs_cluster_name) && \
		SERVICE=$$(terraform output -raw ecs_service_name) && \
		echo "Forcing new deployment of $$SERVICE on $$CLUSTER..." && \
		aws ecs update-service --cluster $$CLUSTER --service $$SERVICE --force-new-deployment --region $(REGION) > /dev/null && \
		echo "Deployment triggered. Run 'make logs' to monitor."

# =============================================================================
# Database migrations
# =============================================================================

migrate:
	@source ./load-env.sh && \
		CLUSTER=$$(terraform output -raw ecs_cluster_name) && \
		TASK_DEF=$$(terraform output -raw ecs_task_definition) && \
		SUBNETS=$$(terraform output -raw public_subnets) && \
		SG=$$(terraform output -raw ecs_security_group_id) && \
		CONTAINER=$$(terraform output -raw ecs_task_definition) && \
		echo "Running migrations on cluster $$CLUSTER..." && \
		aws ecs run-task \
			--cluster $$CLUSTER \
			--task-definition $$TASK_DEF \
			--launch-type FARGATE \
			--network-configuration "awsvpcConfiguration={subnets=[$$SUBNETS],securityGroups=[$$SG],assignPublicIp=ENABLED}" \
			--overrides "{\"containerOverrides\":[{\"name\":\"$$CONTAINER\",\"command\":[\"bash\",\"scripts/run_all_migrations.sh\"]}]}" \
			--region $(REGION) && \
		echo "Migration task started. Check CloudWatch logs for progress."

# =============================================================================
# Logs
# =============================================================================

logs:
	@source ./load-env.sh && \
		LOG_GROUP=$$(terraform output -raw log_group_name 2>/dev/null || echo "/ecs/lfx-ai-dev") && \
		echo "Tailing logs from $$LOG_GROUP..." && \
		aws logs tail $$LOG_GROUP --follow --since 10m --region $(REGION)

# =============================================================================
# Helpers
# =============================================================================

url:
	@URL=$$(terraform output -raw app_url 2>/dev/null) && \
		if [ -z "$$URL" ]; then echo "No deployment found. Run 'make apply' first."; exit 1; fi && \
		echo "" && \
		echo "AgentOS API Docs: $$URL" && \
		echo ""
