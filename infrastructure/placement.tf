resource "aws_placement_group" "analytics_spread" {
  name         = "ec2-analytics-spread"
  strategy     = "spread"
  spread_level = "rack"

  tags = {
    Project = "EC2 Distributed Analytics"
  }
}

resource "aws_instance" "spread_demo" {
  count = 2

  ami           = data.aws_ssm_parameter.al2023.value
  instance_type = "t3.micro"

  subnet_id       = var.primary_subnet_id
  placement_group = aws_placement_group.analytics_spread.name

  vpc_security_group_ids = [
    aws_security_group.analytics.id
  ]

  associate_public_ip_address = false

  root_block_device {
    volume_size           = 10
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_tokens = "required"
  }

  credit_specification {
    cpu_credits = "standard"
  }

  tags = {
    Name    = "ec2-analytics-spread-${count.index + 1}"
    Project = "EC2 Distributed Analytics"
  }
}