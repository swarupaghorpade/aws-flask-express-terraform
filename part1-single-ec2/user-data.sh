
#!/bin/bash

set -euxo pipefail

# Update Ubuntu
apt-get update -y
apt-get upgrade -y

# Install required tools
apt-get install -y \
    git \
    curl \
    wget \
    nginx \
    rsync \
    python3 \
    python3-pip \
    python3-venv \
    fontconfig \
    openjdk-21-jre

# Install Node.js 22
curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
apt-get install -y nodejs

# Install Jenkins
install -d -m 0755 /etc/apt/keyrings

curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key \
    -o /etc/apt/keyrings/jenkins-keyring.asc

chmod 644 /etc/apt/keyrings/jenkins-keyring.asc

echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
    > /etc/apt/sources.list.d/jenkins.list

apt-get update -y
apt-get install -y jenkins

# Create Flask application
mkdir -p /opt/flask-app

printf '%s' '${flask_app_b64}' | base64 -d > /opt/flask-app/app.py
printf '%s' '${flask_requirements_b64}' | base64 -d > /opt/flask-app/requirements.txt

cd /opt/flask-app

python3 -m venv venv

/opt/flask-app/venv/bin/pip install --upgrade pip
/opt/flask-app/venv/bin/pip install -r requirements.txt

# Create Express application
mkdir -p /opt/express-app

printf '%s' '${express_app_b64}' | base64 -d > /opt/express-app/app.js
printf '%s' '${express_package_b64}' | base64 -d > /opt/express-app/package.json

cd /opt/express-app

npm install --omit=dev

# Give Jenkins ownership of application directories
chown -R jenkins:jenkins /opt/flask-app /opt/express-app

# Flask systemd service
cat > /etc/systemd/system/flask.service <<'EOF'
[Unit]
Description=Flask Backend
After=network.target

[Service]
User=jenkins
Group=jenkins
WorkingDirectory=/opt/flask-app
Environment=PORT=5000
ExecStart=/opt/flask-app/venv/bin/gunicorn --bind 127.0.0.1:5000 app:app
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# Express systemd service
cat > /etc/systemd/system/express.service <<'EOF'
[Unit]
Description=Express Frontend
After=network.target flask.service

[Service]
User=jenkins
Group=jenkins
WorkingDirectory=/opt/express-app
Environment=PORT=3000
Environment=BACKEND_URL=http://127.0.0.1:5000
ExecStart=/usr/bin/node /opt/express-app/app.js
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# Allow Jenkins to restart only application services
cat > /etc/sudoers.d/jenkins-apps <<'EOF'
jenkins ALL=(root) NOPASSWD: /usr/bin/systemctl restart flask, /usr/bin/systemctl restart express
EOF

chmod 440 /etc/sudoers.d/jenkins-apps
visudo -cf /etc/sudoers.d/jenkins-apps

# Configure Nginx reverse proxy
cat > /etc/nginx/sites-available/flask-express <<'EOF'
server {
    listen 80;
    server_name _;

    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
EOF

rm -f /etc/nginx/sites-enabled/default

ln -s /etc/nginx/sites-available/flask-express \
    /etc/nginx/sites-enabled/flask-express

# Start services
systemctl daemon-reload

systemctl enable jenkins
systemctl enable flask
systemctl enable express
systemctl enable nginx

systemctl start flask
systemctl start express
systemctl restart nginx
systemctl start jenkins

echo "Flask, Express, Jenkins and Nginx installation completed"
