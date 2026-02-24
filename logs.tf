resource "aws_cloudwatch_log_group" "ecs" {
  name              = "/ecs/${local.prefix}"
  retention_in_days = 14

  tags = { Name = "${local.prefix}-logs" }
}
