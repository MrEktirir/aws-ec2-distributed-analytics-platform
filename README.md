# AWS EC2 Distributed Analytics Platform

A distributed data analytics platform built on Amazon EC2, demonstrating infrastructure automation, load balancing, fault tolerance, temporary compute provisioning, and physical infrastructure isolation using Terraform.

## Project Overview

This project simulates an e-commerce analytics platform that processes sales transactions and provides analytical insights through a centralized REST API and distributed batch processing workers.

The infrastructure evolves from a single EC2 analytics server into a distributed architecture addressing availability, scalability, workload isolation, and infrastructure reproducibility.

## Architecture

```mermaid
flowchart TD
    G[Python Data Generator] --> S3[(Amazon S3)]
    C[Internal API Client] --> ALB[Application Load Balancer]

    subgraph API[Analytics API Layer]
        ALB --> A1[EC2 API - AZ 1]
        ALB --> A2[EC2 API - AZ 2]
    end

    S3 --> A1
    S3 --> A2

    Q[Amazon SQS] --> W1
    Q --> W2
    Q --> W3

    subgraph Fleet[EC2 Instant Fleet]
        W1[On-Demand Worker]
        W2[Spot Worker]
        W3[Spot Worker]
    end

    S3 --> Fleet
    Fleet --> R[(S3 Analytics Reports)]

    subgraph Spread[Spread Placement Group]
        P1[EC2 - Rack 1]
        P2[EC2 - Rack 2]
    end

    TF[Terraform] -. Infrastructure Management .-> API
    TF -. Infrastructure Management .-> Spread
    CLI[AWS CLI] -. Fleet Provisioning .-> Fleet
```

The placement group represents a separate infrastructure experiment rather than a dependency of the analytics application.

## Technologies

| Technology | Purpose |
|---|---|
| Amazon EC2 | Application hosting and batch processing |
| Application Load Balancer | Request distribution and health-based routing |
| EC2 Fleet | Temporary heterogeneous compute capacity |
| EC2 Spot Instances | Cost-oriented batch processing |
| EC2 Placement Groups | Physical infrastructure isolation |
| Amazon S3 | Dataset and analytics report storage |
| Amazon SQS | Batch task distribution |
| AWS IAM | Instance-level permissions |
| AWS Systems Manager | Secure instance access |
| Terraform | Infrastructure as Code |
| Python | Data generation and processing |
| FastAPI | REST API |
| Pandas | Data analytics |
| Boto3 | AWS service integration |
| systemd | Application lifecycle management |

## Dataset

The project uses a reproducible synthetic e-commerce dataset containing 100,000 sales transactions.

Dataset attributes:

- Transaction ID
- Product ID
- Product category
- Geographic region
- Quantity
- Unit price
- Transaction date

The dataset is generated locally and uploaded to Amazon S3.

## Analytics API

| Endpoint | Description |
|---|---|
| `/health` | Application health and instance hostname |
| `/revenue` | Total sales revenue |
| `/regions` | Revenue grouped by geographic region |
| `/categories` | Revenue grouped by product category |
| `/top-products` | Top 10 products by quantity sold |

Observed total revenue:

```json
{
  "total_revenue": 141678807.77
}
```

## Implementation Stages

### 1. Infrastructure as Code

Terraform provisions the networking, storage, IAM permissions, compute resources, load balancing components, and placement group.

EC2 User Data automatically installs application dependencies and configures the analytics API as a systemd service.

### 2. Multi-AZ Analytics API

Two EC2 instances host identical analytics applications in separate Availability Zones.

An internal Application Load Balancer distributes requests between healthy instances.

### 3. Application Failover

Application failure was simulated by stopping the analytics service on the primary instance.

| Test | Primary responses | Secondary responses |
|---|---:|---:|
| Normal operation | 5 | 5 |
| Primary unhealthy | 0 | 10 |
| Primary recovered | 5 | 5 |

The load balancer excluded the unhealthy target and resumed request distribution after recovery.

These observations were recorded after health-check convergence and do not establish zero downtime during transitions.

### 4. Temporary Batch Processing with EC2 Fleet

EC2 Instant Fleet provisions temporary compute capacity for regional analytics workloads.

Fleet configuration:

- Total weighted capacity: 6
- On-Demand capacity: 2
- Spot capacity: 4
- Capacity weight per instance: 2
- Spot allocation strategy: price-capacity-optimized
- On-Demand allocation strategy: lowest-price
- Multiple candidate instance types and Availability Zones

Each worker retrieves a regional analytics task from Amazon SQS, processes the dataset, and writes a JSON report to Amazon S3.

The Terraform EC2 Fleet implementation encountered an API validation error. AWS CLI provisioning was used as a successful alternative.

### 5. Batch Processing Results

| Report | Completion time (UTC) | Size |
|---|---|---:|
| Asia | 11:06:14 | 308 bytes |
| North America | 11:06:18 | 316 bytes |
| Europe | 11:06:54 | 307 bytes |

All three requested reports were generated successfully on December 1, 2026.

The interval between the first and final report creation was 40 seconds. This interval does not represent total infrastructure provisioning or batch execution time.

### 6. Spread Placement Group

Two EC2 instances were provisioned in the same Availability Zone using a rack-level Spread Placement Group.

This experiment demonstrates how placement strategies can complement Availability Zone isolation.

Physical rack locations and hardware failure behavior were not independently tested.

## Repository Structure

```text
.
├── infrastructure/
│   ├── providers.tf
│   ├── variables.tf
│   ├── terraform.tfvars.example
│   ├── network.tf
│   ├── s3.tf
│   ├── iam.tf
│   ├── ec2.tf
│   ├── alb.tf
│   ├── sqs.tf
│   ├── batch-iam.tf
│   ├── batch-launch-template.tf
│   ├── fleet.tf.disabled
│   ├── fleet-request.example.json
│   ├── placement.tf
│   ├── user-data.sh
│   └── batch-user-data.sh
├── src/
│   ├── generate_data.py
│   ├── app.py
│   └── batch_worker.py
├── requirements.txt
├── .gitignore
├── LICENSE
└── README.md
```

## Deployment

### Prerequisites

- AWS account
- AWS CLI with configured authentication
- Terraform
- Python 3
- Default VPC with suitable subnets in multiple Availability Zones
- Required AWS service permissions

The demonstrated deployment region is `eu-central-1`.

### Configure Terraform

```bash
cd infrastructure
cp terraform.tfvars.example terraform.tfvars
terraform init
```

Populate `terraform.tfvars` with your AWS profile, unique bucket name, and subnet IDs.

### Generate and Upload the Dataset

Create the S3 bucket before deploying the analytics servers:

```bash
terraform apply -target=aws_s3_bucket.sales_data
```

Generate the dataset:

```bash
cd ..
python3 src/generate_data.py
```

Upload the generated CSV using your configured AWS credentials:

```bash
aws s3 cp data/sales.csv \
  s3://YOUR_BUCKET_NAME/raw/sales.csv
```

### Deploy Infrastructure

```bash
cd infrastructure
terraform plan
terraform apply
```

### Execute Batch Processing

Submit regional tasks to the provisioned SQS queue.

Populate `fleet-request.example.json` with the generated Launch Template ID, valid subnet IDs, and a unique client token. Save the populated configuration as `fleet-request.json`.

Create the Fleet:

```bash
aws ec2 create-fleet \
  --cli-input-json file://fleet-request.json \
  --region eu-central-1
```

The batch workers process the queued tasks and store their results under the S3 `reports/` prefix.

## Security

- Internal Application Load Balancer
- Restricted application ingress through security groups
- IAM instance profiles instead of embedded AWS credentials
- IMDSv2 required
- Encrypted EBS volumes
- AWS Systems Manager access
- No SSH key requirement
- Terraform state and generated datasets excluded from version control

## Limitations

This project is an educational infrastructure implementation rather than a production-ready analytics platform.

- Analytics datasets are loaded into application memory.
- API authentication and HTTPS are not implemented.
- Batch workers execute one task per instance.
- Batch processing does not implement exactly-once delivery.
- Report calculations were not independently reconciled against the source dataset.
- Physical rack isolation was not independently tested.
- EC2 Fleet does not automatically replace interrupted capacity in Instant mode.
- The Terraform Fleet configuration is retained as a disabled reference.
- Python applications retain Frankfurt-specific AWS client configuration.
- The final parameterized Terraform configuration was not redeployed after cleanup.

## Resource Cleanup

EC2 Fleet resources were removed using AWS CLI, and the absence of active batch workers was confirmed.

After emptying the S3 bucket, the remaining infrastructure was removed using Terraform:

```bash
terraform destroy
```

Observed result:

```text
Destroy complete! Resources: 23 destroyed.
```

Account-level authentication infrastructure was preserved for future AWS projects.

## Learning Outcomes

- Declarative infrastructure provisioning
- Terraform dependency management
- Multi-AZ application deployment
- Application Load Balancer configuration
- Health-based routing and application recovery
- Temporary compute provisioning with EC2 Fleet
- Mixed On-Demand and Spot capacity
- Queue-driven batch processing
- Rack-level placement strategies
- AWS resource lifecycle management
- Infrastructure cleanup and cost awareness

## License

MIT License.