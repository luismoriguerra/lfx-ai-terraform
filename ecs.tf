# -----------------------------------------------------------------------------
# ECS Cluster
# -----------------------------------------------------------------------------
resource "aws_ecs_cluster" "main" {
  name = "${local.prefix}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = { Name = "${local.prefix}-cluster" }
}

# -----------------------------------------------------------------------------
# Task Definition
# -----------------------------------------------------------------------------
resource "aws_ecs_task_definition" "app" {
  family                   = "${local.prefix}-agent-os"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.ecs_cpu
  memory                   = var.ecs_memory
  execution_role_arn       = local.execution_role_arn
  task_role_arn            = local.task_role_arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  container_definitions = jsonencode([
    {
      name      = "${local.prefix}-agent-os"
      image     = "${aws_ecr_repository.app.repository_url}:latest"
      essential = true
      cpu       = 0

      portMappings = [{
        containerPort = var.container_port
        hostPort      = var.container_port
        protocol      = "tcp"
      }]

      # All environment variables passed directly (dev mode).
      # The existing ecsTaskExecutionRole lacks Secrets Manager access,
      # so secrets are inlined here. For prod, use Secrets Manager with
      # a role that has secretsmanager:GetSecretValue.
      environment = [
        { name = "AGENT_OS_PORT", value = tostring(var.container_port) },
        { name = "DB_HOST", value = aws_db_instance.main.address },
        { name = "DB_PORT", value = tostring(aws_db_instance.main.port) },
        { name = "DB_USER", value = var.db_username },
        { name = "DB_PASS", value = random_password.db_password.result },
        { name = "DB_DATABASE", value = var.db_name },
        { name = "WAIT_FOR_DB", value = "True" },
        { name = "DOCKER_CONTAINER", value = "true" },
        { name = "PRINT_ENV_ON_LOAD", value = "False" },
        { name = "DISABLE_AGNO_CACHE", value = "true" },
        { name = "AGNO_MONITOR", value = "True" },
        { name = "CLAUDE_CODE_USE_BEDROCK", value = "1" },
        { name = "AWS_DEFAULT_REGION", value = var.region },
        { name = "SNOWFLAKE_PRIVATE_KEY_PATH", value = "/app/.sf/rsa_key.p8" },
        { name = "ENVIRONMENT", value = var.environment },
        { name = "OS_SECURITY_KEY", value = var.os_security_key },
        { name = "SNOWFLAKE_HOST", value = var.snowflake_host },
        { name = "SNOWFLAKE_ACCOUNT", value = var.snowflake_account },
        { name = "SNOWFLAKE_WAREHOUSE", value = var.snowflake_warehouse },
        { name = "SNOWFLAKE_ROLE", value = var.snowflake_role },
        { name = "SNOWFLAKE_USER", value = var.snowflake_user },
        { name = "COPILOT_DATABASE_URL", value = var.copilot_database_url },
        { name = "LF_COPILOT_DEV_DB_URL", value = var.lf_copilot_dev_db_url },
        { name = "TINYBIRD_SALES_LEAD_GENERATION_TOKEN", value = var.tinybird_token },
        { name = "GITHUB_TOKEN", value = var.github_token },
        { name = "EXA_API_KEY", value = var.exa_api_key },
        { name = "OPENAI_API_KEY", value = var.openai_api_key },
        { name = "APOLLO_API_KEY", value = var.apollo_api_key },
        { name = "CLEARBIT_API_KEY", value = var.clearbit_api_key },
        { name = "OBOT_API_KEY", value = var.obot_api_key },
        { name = "SALESFORCE_CLIENT_ID", value = var.salesforce_client_id },
        { name = "SALESFORCE_CLIENT_SECRET", value = var.salesforce_client_secret },
        { name = "SALESFORCE_DOMAIN", value = var.salesforce_domain },
        { name = "AUTH0_ISSUER", value = var.auth0_issuer },
        { name = "AUTH0_CLIENT_ID", value = var.auth0_client_id },
        { name = "AUTH0_CLIENT_SECRET", value = var.auth0_client_secret },
        { name = "API_GW_API_URL", value = var.api_gw_api_url },
        { name = "GOOGLE_SERVICE_ACCOUNT_JSON", value = var.google_service_account_json },
        { name = "LANGWATCH_API_KEY", value = var.langwatch_api_key },
        { name = "BROWSERBASE_API_KEY", value = var.browserbase_api_key },
        { name = "BROWSERBASE_PROJECT_ID", value = var.browserbase_project_id },
        { name = "SES_SMTP_USERNAME", value = var.ses_smtp_username },
        { name = "SES_SMTP_PASSWORD", value = var.ses_smtp_password },
        { name = "SES_SENDER_EMAIL", value = var.ses_sender_email },
        { name = "HUBSPOT_ACCESS_TOKEN", value = var.hubspot_access_token },
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = var.region
          "awslogs-stream-prefix" = "agent-os"
        }
      }
    }
  ])

  tags = { Name = "${local.prefix}-task-def" }
}

# -----------------------------------------------------------------------------
# ECS Service
# -----------------------------------------------------------------------------
resource "aws_ecs_service" "app" {
  name             = "${local.prefix}-service"
  cluster          = aws_ecs_cluster.main.id
  task_definition  = aws_ecs_task_definition.app.arn
  desired_count    = var.desired_count
  launch_type      = "FARGATE"
  platform_version = "LATEST"

  health_check_grace_period_seconds = 120
  enable_execute_command            = true

  deployment_maximum_percent         = 200
  deployment_minimum_healthy_percent = 50

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  network_configuration {
    subnets          = var.use_nat_gateway ? aws_subnet.private[*].id : aws_subnet.public[*].id
    security_groups  = [aws_security_group.ecs.id]
    assign_public_ip = var.use_nat_gateway ? false : true
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.app.arn
    container_name   = "${local.prefix}-agent-os"
    container_port   = var.container_port
  }

  depends_on = [aws_lb_listener.http]

  tags = { Name = "${local.prefix}-service" }
}
