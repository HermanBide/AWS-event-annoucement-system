# =================================================================================================================================
# AWS Event Announcer
# ===============================================================================================================
# Event Announcing system with SNS, lambda, S3, DynamoDB
# Primary: us-west-1
# ===============================================================================================================

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
  required_version = ">= 1.0"
}

provider "aws" {
  region = var.aws_region
}

# ================================================================================================================
# S3 Bucket
# ================================================================================================================
resource "aws_s3_bucket" "frontend" {
  bucket = "${var.project_name}-fronted-bucket"

  tags = {
    Name        = "frontend bucket"
  }
}

# 1. THE FILE UPLOAD (my index.html)
# resource "aws_s3_object" "index" {
#   bucket       = aws_s3_bucket.frontend.id
#   key          = "index.html"
#   source       = "../frontend/index.html"
#   content_type = "text/html"
# }

# # Upload style.css
# resource "aws_s3_bucket_object" "style_css" {
#   bucket = aws_s3_bucket.frontend.id
#   key    = "styles.css"
#   source = "../frontend/styles.css"
#   content_type = "text/css"
# }

# # Upload event.json
# resource "aws_s3_bucket_object" "event_json" {
#   bucket = aws_s3_bucket.frontend.id
#   key    = "event.json"
#   source = "../frontend/event.json"
#   content_type = "application/json"
# }

locals {
  frontend_files = ["index.html", "style.css", "event.json"]
}

resource "aws_s3_bucket_object" "frontend_files" {
  for_each = toset(local.frontend_files)
  bucket   = aws_s3_bucket.frontend.id
  key      = each.value
  source   = "frontend/${each.value}"
  content_type = lookup({
    "index.html" = "text/html"
    "style.css"  = "text/css"
    "event.json" = "application/json"
  }, each.value)
}

# 2. THE WEBSITE SETTINGS (Tells S3 it's a website)
resource "aws_s3_bucket_website_configuration" "frontend_config" {
  bucket = aws_s3_bucket.frontend.id

  index_document {
    suffix = "index.html"
  }
}

# 3. UNLOCK PUBLIC ACCESS (The "Safety Lock")
resource "aws_s3_bucket_public_access_block" "frontend_unlock" {
  bucket = aws_s3_bucket.frontend.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# 4. THE PUBLIC POLICY (Allows everyone to see the site)
resource "aws_s3_bucket_policy" "allow_public_access" {
  # This depends_on ensures the "unlock" happens BEFORE the policy is applied
  depends_on = [aws_s3_bucket_public_access_block.frontend_unlock]
  bucket     = aws_s3_bucket.frontend.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = ["s3:GetObject"]
        Resource  = "${aws_s3_bucket.frontend.arn}/*"
      },
    ]
  })
}


# ===========================================================
# SNS 
# ===========================================================

resource "aws_sns_topic" "event_notifications" {
  name = "${var.project_name}-notification"
}

resource "aws_sns_topic_subscription" "email_subscription" {
    topic_arn = aws_sns_topic.event_notifications.arn
    protocol = "email"
    endpoint = "bideherman@yahoo.com"
}
