pipeline {
    agent any

    options {
        timestamps()
    }

    environment {
        FLASK_DIR = "/opt/flask-app"
        EXPRESS_DIR = "/opt/express-app"
    }

    stages {

        stage('Checkout') {
            steps {
                git branch: 'main',
                    url: 'https://github.com/swarupaghorpade/aws-flask-express-terraform.git'
            }
        }

        stage('Validate Applications') {
            steps {
                sh '''
                    echo "Checking Flask files..."
                    test -f flask-backend/app.py
                    test -f flask-backend/requirements.txt
                    python3 -m py_compile flask-backend/app.py

                    echo "Checking Express files..."
                    test -f express-frontend/app.js
                    test -f express-frontend/package.json
                    node --check express-frontend/app.js

                    echo "Application validation successful"
                '''
            }
        }

        stage('Deploy Flask') {
            steps {
                sh '''
                    echo "Deploying Flask..."
                    cp -r flask-backend/. "$FLASK_DIR/"

                    "$FLASK_DIR/venv/bin/pip" install \
                        -r "$FLASK_DIR/requirements.txt"

                    echo "Flask deployment completed"
                '''
            }
        }

        stage('Deploy Express') {
            steps {
                sh '''
                    echo "Deploying Express..."
                    cp -r express-frontend/. "$EXPRESS_DIR/"

                    cd "$EXPRESS_DIR"
                    npm ci --omit=dev

                    echo "Express deployment completed"
                '''
            }
        }

        stage('Restart Applications') {
            steps {
                sh '''
                    sudo -n /usr/bin/systemctl restart flask
                    sudo -n /usr/bin/systemctl restart express

                    echo "Flask and Express restarted"
                '''
            }
        }

        stage('Verify Deployment') {
            steps {
                sh '''
                    sleep 5

                    echo "Checking Flask..."
                    curl -fsS http://127.0.0.1:5000/

                    echo "Checking Express..."
                    curl -fsS http://127.0.0.1:3000/

                    echo "Checking Flask API through Express..."
                    curl -fsS http://127.0.0.1:3000/api

                    echo "Deployment successful!"
                '''
            }
        }
    }

    post {
        success {
            echo 'SUCCESS: Flask and Express deployed successfully!'
        }

        failure {
            echo 'FAILED: Check Jenkins console output for errors.'
        }
    }
}
