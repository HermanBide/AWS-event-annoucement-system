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
  bucket = "${var.project_name}-frontend-bucket"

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
  frontend_files = ["index.html", "styles.css", "event.json", "script.js"]
}

resource "aws_s3_object" "frontend_files" {
  for_each = toset(local.frontend_files)
  bucket   = aws_s3_bucket.frontend.id
  key      = each.value
  source   = "../frontend/${each.value}"
  content_type = lookup({
    "index.html" = "text/html"
    "styles.css"  = "text/css"
    "event.json" = "application/json"
    "script.js" = "application/javascript"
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

# ================================================================================================
# LAMBDA
# ================================================================================================

# create an IAM role for lambda
resource "aws_iam_role" "lambda_role" {
  name = "${var.project_name}-lambda-role"

    assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
    }]
  })
}

#Get Permission
resource "aws_iam_role_policy" "lambda_policy" {
  name = "${var.project_name}-lambda-policy"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sns:Publish" #Allows Lambda to send notifications
        ]
        Resource = aws_sns_topic.event_notifications.arn
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "*" #Required so Lambda can log execution
      }
    ]
  })
}


# Lambda Function
# ========================================================================================================

# Zip for the Subscribe function
data "archive_file" "subscribe_zip" {
  type        = "zip"
  source_file = "lambda/subscribe.py"
  output_path = "lambda/subscribe.zip"
}

# Zip for the Create Event function
data "archive_file" "create_event_zip" {
  type        = "zip"
  source_file = "lambda/create-event.py"
  output_path = "lambda/create_event.zip"
}

resource "aws_lambda_function" "create_event" {
  function_name = "${var.project_name}-create-event"
  role          = aws_iam_role.lambda_role.arn
  handler       = "create_event.lambda_handler"
  runtime       = "python3.9"

  # filename      = "lambda/create-event.py"
  filename         = data.archive_file.create_event_zip.output_path
  source_code_hash = data.archive_file.create_event_zip.output_base64sha256

  environment {
    variables = {
      TOPIC_ARN = aws_sns_topic.event_notifications.arn #pass SNS arn dynamically
    }
  }
}

# Lambda Subscribe
resource "aws_lambda_function" "subscribe" {
  function_name = "${var.project_name}-subscribe"
  role          = aws_iam_role.lambda_role.arn
  handler       = "subscribe.lambda_handler"
  runtime       = "python3.9"

  # filename      = "lambda/subscribe.zip"
   filename         = data.archive_file.subscribe_zip.output_path
  source_code_hash = data.archive_file.subscribe_zip.output_base64sha256

  environment {
    variables = {
      TOPIC_ARN = aws_sns_topic.event_notifications.arn
    }
  }
}


# =====================================================================================================
# API Gateway
# =====================================================================================================
resource "aws_apigatewayv2_api" "http_api" {
  name          = "${var.project_name}-api"
  protocol_type = "HTTP"
cors_configuration {
  allow_origins = ["*"]
  allow_methods = ["POST", "GET"]
  allow_headers = ["*"]
}
}


# Event integration
resource "aws_apigatewayv2_integration" "create_event_integration" {
  api_id           = aws_apigatewayv2_api.http_api.id
  integration_type = "AWS_PROXY" #passes request directly to Lambda
  integration_uri  = aws_lambda_function.create_event.invoke_arn
}

# Event Route
resource "aws_apigatewayv2_route" "create_event_route" {
  api_id    = aws_apigatewayv2_api.http_api.id
  route_key = "POST /create-event"
  target    = "integrations/${aws_apigatewayv2_integration.create_event_integration.id}"
}

# Deploy API
resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.http_api.id
  name        = "$default"
  auto_deploy = true
}

# Allow API Gateway to Call Lambda
resource "aws_lambda_permission" "api_permission" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.create_event.function_name
  principal     = "apigateway.amazonaws.com"
}