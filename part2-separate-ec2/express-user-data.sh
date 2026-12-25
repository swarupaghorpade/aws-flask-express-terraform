#!/bin/bash

set -eux

apt-get update -y

apt-get install -y curl

curl -fsSL https://deb.nodesource.com/setup_20.x | bash -

apt-get install -y nodejs

mkdir -p /opt/express-app

echo '${express_app_b64}' | base64 -d > /opt/express-app/app.js

echo '${package_b64}' | base64 -d > /opt/express-app/package.json

cd /opt/express-app

npm install --omit=dev

cat > /etc/systemd/system/express.service <<'EOF'
[Unit]
Description=Express Frontend
After=network.target

[Service]
WorkingDirectory=/opt/express-app
Environment=PORT=3000
Environment=BACKEND_URL=http://${flask_private_ip}:5000
ExecStart=/usr/bin/node /opt/express-app/app.js
Restart=always

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable express
systemctl start express
