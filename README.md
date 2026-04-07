## 🚀 Event Announcement System (Serverless on AWS)

### 📌 Overview

This project is a fully serverless event announcement system built on AWS. It allows users to subscribe via email and receive notifications whenever a new event is created.

The system leverages an event-driven architecture using AWS managed services, ensuring scalability, low cost, and minimal operational overhead.

---

### 🏗️ Architecture

* **Frontend**: Static website hosted on Amazon S3
* **API Layer**: Amazon API Gateway (HTTP API)
* **Compute**: AWS Lambda (Python)
* **Messaging**: Amazon SNS (email notifications)
* **Infrastructure as Code**: Terraform

---

### ⚙️ How It Works

1. Users access the static website hosted on S3.
2. Users subscribe via the `/subscribe` API endpoint.
3. The subscribe Lambda function registers the email with an SNS topic.
4. When a new event is created via `/create-event`:

   * The Lambda function publishes a message to SNS.
   * SNS sends email notifications to all subscribers.

---

### 🔁 Architecture Flow

User → S3 Website → API Gateway → Lambda → SNS → Email Subscribers

---

### 💡 Key Features

* Fully serverless architecture
* Event-driven design using SNS
* Infrastructure managed with Terraform
* Cost-efficient (runs within AWS Free Tier)
* Scalable and production-ready design pattern

---
### 🛠️ Deployment

```bash
terraform init
terraform plan
terraform apply
```

---

### ⚠️ Important Notes

* SNS email subscriptions require manual confirmation.
* Ensure your AWS credentials are configured before deployment.
* Destroy resources after testing to avoid unexpected charges:

```bash
terraform destroy
```
