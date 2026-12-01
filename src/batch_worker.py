import os
import json
import socket

import boto3
import pandas as pd

bucket_name = os.environ["BUCKET_NAME"]
queue_url = os.environ["QUEUE_URL"]

s3 = boto3.client("s3", region_name="eu-central-1")
sqs = boto3.client("sqs", region_name="eu-central-1")


def process_job(region):
    response = s3.get_object(
        Bucket=bucket_name,
        Key="raw/sales.csv"
    )

    df = pd.read_csv(response["Body"])

    regional_data = df[df["region"] == region].copy()

    regional_data["revenue"] = (
        regional_data["quantity"]
        * regional_data["unit_price"]
    )

    report = {
        "region": region,
        "worker": socket.gethostname(),
        "transaction_count": len(regional_data),
        "total_revenue": round(
            float(regional_data["revenue"].sum()), 2
        ),
        "category_revenue": (
            regional_data.groupby("category")["revenue"]
            .sum()
            .round(2)
            .to_dict()
        )
    }

    report_key = (
        f"reports/{region.lower().replace(' ', '-')}.json"
    )

    s3.put_object(
        Bucket=bucket_name,
        Key=report_key,
        Body=json.dumps(report, indent=2),
        ContentType="application/json"
    )

    print(f"Completed: {report_key}", flush=True)


def main():
    response = sqs.receive_message(
        QueueUrl=queue_url,
        MaxNumberOfMessages=1,
        WaitTimeSeconds=20
    )

    messages = response.get("Messages", [])

    if not messages:
        print("No job available.", flush=True)
        return

    message = messages[0]
    job = json.loads(message["Body"])

    process_job(job["region"])

    sqs.delete_message(
        QueueUrl=queue_url,
        ReceiptHandle=message["ReceiptHandle"]
    )


if __name__ == "__main__":
    main()