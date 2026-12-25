#!/bin/bash

set -eux

apt-get update -y

apt-get install -y python3 python3-venv python3-pip

mkdir -p /opt/flask-app

echo '${flask_app_b64}' | base64 -d > /opt/flask-app/app.py

echo '${requirements_b64}' | base64 -d > /opt/flask-app/requirements.txt

cd /opt/flask-app

python3 -m venv venv

/opt/flask-app/venv/bin/pip install -r requirements.txt

cat > /etc/systemd/system/flask.service <<'EOF'
[Unit]
Description=Flask Backend
After=network.target

[Service]
WorkingDirectory=/opt/flask-app
ExecStart=/opt/flask-app/venv/bin/gunicorn --bind 0.0.0.0:5000 app:app
Restart=always

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable flask
systemctl start flask
