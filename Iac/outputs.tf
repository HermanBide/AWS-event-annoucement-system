output "website_url" {
    value = aws_s3_bucket_website_configuration.frontend_config.website_endpoint
}

output "aws_sns_topic" {
 value = aws_sns_topic.event_notification.arn
} 