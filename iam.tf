data "aws_caller_identity" "current" {}

locals {
  create_iam_roles   = var.ecs_execution_role_arn == "" && var.ecs_task_role_arn == ""
  execution_role_arn = local.create_iam_roles ? aws_iam_role.ecs_execution[0].arn : var.ecs_execution_role_arn
  task_role_arn      = local.create_iam_roles ? aws_iam_role.ecs_task[0].arn : var.ecs_task_role_arn
}

# -----------------------------------------------------------------------------
# ECS Task Execution Role (pulls images, reads secrets, writes logs)
# Only created if no existing role ARN is provided.
# -----------------------------------------------------------------------------
resource "aws_iam_role" "ecs_execution" {
  count = local.create_iam_roles ? 1 : 0
  name  = "${local.prefix}-ecs-execution"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })

  tags = { Name = "${local.prefix}-ecs-execution-role" }
}

resource "aws_iam_role_policy_attachment" "ecs_execution_base" {
  count      = local.create_iam_roles ? 1 : 0
  role       = aws_iam_role.ecs_execution[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "ecs_execution_secrets" {
  count = local.create_iam_roles ? 1 : 0
  name  = "${local.prefix}-read-secrets"
  role  = aws_iam_role.ecs_execution[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = "arn:aws:secretsmanager:${var.region}:${data.aws_caller_identity.current.account_id}:secret:${local.prefix}/*"
    }]
  })
}

# -----------------------------------------------------------------------------
# ECS Task Role (runtime permissions: Bedrock, S3)
# Only created if no existing role ARN is provided.
# -----------------------------------------------------------------------------
resource "aws_iam_role" "ecs_task" {
  count = local.create_iam_roles ? 1 : 0
  name  = "${local.prefix}-ecs-task"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })

  tags = { Name = "${local.prefix}-ecs-task-role" }
}

resource "aws_iam_role_policy" "bedrock_access" {
  name = "${local.prefix}-bedrock"
  role = local.create_iam_roles ? aws_iam_role.ecs_task[0].id : element(split("/", var.ecs_task_role_arn), length(split("/", var.ecs_task_role_arn)) - 1)

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "bedrock:InvokeModel",
        "bedrock:InvokeModelWithResponseStream"
      ]
      Resource = [
        "arn:aws:bedrock:*::foundation-model/*",
        "arn:aws:bedrock:${var.region}:${data.aws_caller_identity.current.account_id}:inference-profile/*"
      ]
    }]
  })
}

resource "aws_iam_role_policy" "ecs_exec" {
  count = local.create_iam_roles ? 1 : 0
  name  = "${local.prefix}-ecs-exec"
  role  = aws_iam_role.ecs_task[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "ssmmessages:CreateControlChannel",
        "ssmmessages:CreateDataChannel",
        "ssmmessages:OpenControlChannel",
        "ssmmessages:OpenDataChannel"
      ]
      Resource = "*"
    }]
  })
}
