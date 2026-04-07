import json
import boto3
import os

sns = boto3.client('sns')
TOPIC_ARN = os.environ['TOPIC_ARN']

def lambda_handler(event, context):
    body = json.loads(event['body'])
    message = f"New Event: {body['title']} on {body['date']}"

    sns.publish(
        TopicArn=TOPIC_ARN,
        Message=message,
        Subject="New Event Announcement"
    )

    return {
        "statusCode": 200,
        "body": json.dumps({"message": "Event created and notification sent"})
    }
