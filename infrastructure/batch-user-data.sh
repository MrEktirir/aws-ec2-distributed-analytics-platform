#!/bin/bash
set -e

dnf install -y python3 python3-pip

mkdir -p /opt/batch-worker

cat > /opt/batch-worker/worker.py <<'PYTHON'
${worker_code}
PYTHON

python3 -m venv /opt/batch-worker/venv

/opt/batch-worker/venv/bin/pip install boto3 pandas

export BUCKET_NAME="${bucket_name}"
export QUEUE_URL="${queue_url}"

/opt/batch-worker/venv/bin/python \
  /opt/batch-worker/worker.py