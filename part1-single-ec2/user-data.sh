#!/bin/bash

set -eux

apt-get update -y

apt-get install -y python3 python3-venv python3-pip curl

# Install Node.js 20
curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt-get install -y nodejs

# Create Flask application
mkdir -p /opt/flask-app

echo '${flask_app_b64}' | base64 -d > /opt/flask-app/app.py
echo '${flask_requirements_b64}' | base64 -d > /opt/flask-app/requirements.txt

cd /opt/flask-app

python3 -m venv venv

/opt/flask-app/venv/bin/pip install -r requirements.txt

# Flask systemd service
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

# Create Express application
mkdir -p /opt/express-app

echo '${express_app_b64}' | base64 -d > /opt/express-app/app.js
echo '${express_package_b64}' | base64 -d > /opt/express-app/package.json

cd /opt/express-app

npm install --omit=dev

# Express systemd service
cat > /etc/systemd/system/express.service <<'EOF'
[Unit]
Description=Express Frontend
After=network.target flask.service

[Service]
WorkingDirectory=/opt/express-app
Environment=PORT=3000
Environment=BACKEND_URL=http://127.0.0.1:5000
ExecStart=/usr/bin/node /opt/express-app/app.js
Restart=always

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload

systemctl enable flask express

systemctl start flask
systemctl start express
