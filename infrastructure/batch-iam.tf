resource "aws_iam_role" "batch_worker" {
  name = "ec2-analytics-batch-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "batch_worker" {
  name = "ec2-analytics-batch-policy"
  role = aws_iam_role.batch_worker.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ReadSalesData"
        Effect   = "Allow"
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.sales_data.arn}/raw/*"
      },
      {
        Sid      = "WriteReports"
        Effect   = "Allow"
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.sales_data.arn}/reports/*"
      },
      {
        Sid    = "ProcessJobs"
        Effect = "Allow"
        Action = [
          "sqs:ReceiveMessage",
          "sqs:DeleteMessage"
        ]
        Resource = aws_sqs_queue.analytics_jobs.arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "batch_ssm" {
  role = aws_iam_role.batch_worker.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "batch_worker" {
  name = "ec2-analytics-batch-profile"
  role = aws_iam_role.batch_worker.name
}