resource "aws_sqs_queue" "analytics_jobs" {
  name                       = "ec2-analytics-batch-jobs"
  visibility_timeout_seconds = 120
  receive_wait_time_seconds  = 20
  sqs_managed_sse_enabled    = true

  tags = {
    Project = "EC2 Distributed Analytics"
  }
}