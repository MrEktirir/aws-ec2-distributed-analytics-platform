#!/bin/bash
set -e

# Install Python
dnf install -y python3 python3-pip

# Create application directory
mkdir -p /opt/analytics

# Create application files
cat > /opt/analytics/app.py <<'PYTHON'
${app_code}
PYTHON

cat > /opt/analytics/requirements.txt <<'REQUIREMENTS'
${requirements}
REQUIREMENTS

# Prepare Python environment
python3 -m venv /opt/analytics/venv

/opt/analytics/venv/bin/pip install \
  -r /opt/analytics/requirements.txt

chown -R ec2-user:ec2-user /opt/analytics

# Create systemd service
cat > /etc/systemd/system/analytics.service <<'SERVICE'
[Unit]
Description=Analytics API
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=ec2-user
WorkingDirectory=/opt/analytics
Environment=BUCKET_NAME=${bucket_name}
ExecStart=/opt/analytics/venv/bin/uvicorn app:app --host 0.0.0.0 --port 8000
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
SERVICE

# Enable and start application
systemctl daemon-reload
systemctl enable --now analytics.service