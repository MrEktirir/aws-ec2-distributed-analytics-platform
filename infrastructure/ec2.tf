data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_instance" "analytics" {
  ami           = data.aws_ssm_parameter.al2023.value
  instance_type = "t3.micro"

  subnet_id = var.primary_subnet_id

  vpc_security_group_ids = [
    aws_security_group.analytics.id
  ]

  iam_instance_profile = aws_iam_instance_profile.analytics.name

  associate_public_ip_address = true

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

  user_data = templatefile("${path.module}/user-data.sh", {
    app_code     = file("${path.module}/../src/app.py")
    requirements = file("${path.module}/../requirements.txt")
    bucket_name  = aws_s3_bucket.sales_data.bucket
  })

  user_data_replace_on_change = true

  depends_on = [
    aws_iam_role_policy.s3_read,
    aws_iam_role_policy_attachment.ssm
  ]

  tags = {
    Name    = "ec2-analytics-server"
    Project = "EC2 Distributed Analytics"
  }
}

resource "aws_instance" "analytics_secondary" {
  ami           = data.aws_ssm_parameter.al2023.value
  instance_type = "t3.micro"

  subnet_id = var.secondary_subnet_id

  vpc_security_group_ids = [
    aws_security_group.analytics.id
  ]

  iam_instance_profile = aws_iam_instance_profile.analytics.name

  associate_public_ip_address = true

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

  user_data = templatefile("${path.module}/user-data.sh", {
    app_code     = file("${path.module}/../src/app.py")
    requirements = file("${path.module}/../requirements.txt")
    bucket_name  = aws_s3_bucket.sales_data.bucket
  })

  user_data_replace_on_change = true

  depends_on = [
    aws_iam_role_policy.s3_read,
    aws_iam_role_policy_attachment.ssm
  ]

  tags = {
    Name    = "ec2-analytics-server-02"
    Project = "EC2 Distributed Analytics"
  }
}

moved {
  from = aws_instance.analytics_secondry
  to   = aws_instance.analytics_secondary
}