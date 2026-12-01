resource "aws_lb" "analytics" {
  name               = "ec2-analytics-alb"
  internal           = true
  load_balancer_type = "application"

  security_groups = [
    aws_security_group.alb.id
  ]

  subnets = [
    aws_instance.analytics.subnet_id,
    aws_instance.analytics_secondary.subnet_id
  ]

  tags = {
    Project = "EC2 Distributed Analytics"
  }
}

resource "aws_lb_target_group" "analytics" {
  name        = "ec2-analytics-tg"
  port        = 8000
  protocol    = "HTTP"
  target_type = "instance"
  vpc_id      = data.aws_vpc.default.id

  health_check {
    path                = "/health"
    protocol            = "HTTP"
    interval            = 15
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
    matcher             = "200"
  }
}

resource "aws_lb_target_group_attachment" "primary" {
  target_group_arn = aws_lb_target_group.analytics.arn
  target_id        = aws_instance.analytics.id
  port             = 8000
}

resource "aws_lb_target_group_attachment" "secondary" {
  target_group_arn = aws_lb_target_group.analytics.arn
  target_id        = aws_instance.analytics_secondary.id
  port             = 8000
}

resource "aws_lb_listener" "analytics" {
  load_balancer_arn = aws_lb.analytics.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.analytics.arn
  }
}