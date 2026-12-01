import os
import socket

import boto3
import pandas as pd
from fastapi import FastAPI

app = FastAPI(title="Distributed Analytics API")

s3 = boto3.client("s3", region_name="eu-central-1")

response = s3.get_object(
    Bucket=os.environ["BUCKET_NAME"],
    Key="raw/sales.csv"
)

df = pd.read_csv(response["Body"])
df["revenue"] = df["quantity"] * df["unit_price"]


@app.get("/health")
def health():
    return {
        "status": "healthy",
        "hostname": socket.gethostname()
    }


@app.get("/revenue")
def revenue():
    return {
        "total_revenue": round(float(df["revenue"].sum()), 2)
    }


@app.get("/regions")
def regions():
    return df.groupby("region")["revenue"].sum().round(2).to_dict()


@app.get("/categories")
def categories():
    return df.groupby("category")["revenue"].sum().round(2).to_dict()


@app.get("/top-products")
def top_products():
    return df.groupby("product_id")["quantity"].sum().nlargest(10).to_dict()