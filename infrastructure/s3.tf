resource "aws_s3_bucket" "sales_data" {
  bucket = var.bucket_name

  tags = {
    Name    = "Sales Data"
    Project = "EC2 Distributed Analytics"
  }
}