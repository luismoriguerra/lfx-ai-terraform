# -----------------------------------------------------------------------------
# Application Load Balancer (internet-facing)
# -----------------------------------------------------------------------------
resource "aws_lb" "main" {
  name               = "${local.prefix}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public[*].id

  tags = { Name = "${local.prefix}-alb" }
}

# -----------------------------------------------------------------------------
# Target Group -- forwards to container port 7777
# -----------------------------------------------------------------------------
resource "aws_lb_target_group" "app" {
  name        = "${local.prefix}-tg"
  port        = var.container_port
  protocol    = "HTTP"
  vpc_id      = aws_vpc.main.id
  target_type = "ip"

  health_check {
    enabled             = true
    path                = "/health"
    port                = "traffic-port"
    protocol            = "HTTP"
    interval            = 30
    timeout             = 6
    healthy_threshold   = 3
    unhealthy_threshold = 6
    matcher             = "200"
  }

  tags = { Name = "${local.prefix}-tg" }
}

# -----------------------------------------------------------------------------
# HTTP Listener -- port 80 → target group
# -----------------------------------------------------------------------------
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }

  tags = { Name = "${local.prefix}-http-listener" }
}
