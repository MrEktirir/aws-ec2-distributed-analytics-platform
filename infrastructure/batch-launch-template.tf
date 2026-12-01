resource "aws_launch_template" "batch_worker" {
  name = "ec2-analytics-batch-template"

  image_id      = data.aws_ssm_parameter.al2023.value
  instance_type = "t3.micro"

  iam_instance_profile {
    name = aws_iam_instance_profile.batch_worker.name
  }

  network_interfaces {
    associate_public_ip_address = true
    delete_on_termination       = true

    security_groups = [
      aws_security_group.analytics.id
    ]
  }

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = 10
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  metadata_options {
    http_tokens = "required"
  }

  credit_specification {
    cpu_credits = "standard"
  }

  user_data = base64encode(templatefile(
    "${path.module}/batch-user-data.sh", {
      worker_code = file("${path.module}/../src/batch_worker.py")
      bucket_name = aws_s3_bucket.sales_data.bucket
      queue_url   = aws_sqs_queue.analytics_jobs.url
    }
  ))

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name    = "ec2-analytics-batch-worker"
      Project = "EC2 Distributed Analytics"
    }
  }

  depends_on = [
    aws_iam_role_policy.batch_worker,
    aws_iam_role_policy_attachment.batch_ssm
  ]
}