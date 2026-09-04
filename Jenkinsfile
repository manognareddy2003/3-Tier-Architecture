pipeline {
    agent any

    environment {
        IMAGE_NAME = '3-tier-backend'
        IMAGE_TAG = "ci-${BUILD_NUMBER}"
    }

    stages {

        stage('Verify Jenkins') {
            steps {
                echo 'Jenkins pipeline started successfully'
                sh 'pwd'
                sh 'git --version'
                sh 'python3 --version'
            }
        }

        stage('Unit Tests') {
            steps {
                sh '''
                    python3 -m venv .venv-ci
                    . .venv-ci/bin/activate
                    pip install -r backend/requirements.txt
                    cd backend
                    python -m unittest test_app.py
                '''
            }
        }

        stage('SonarQube Analysis') {
            steps {
                script {
                    def scannerHome = tool 'SonarScanner'

                    withSonarQubeEnv('SonarQube') {
                        sh "${scannerHome}/bin/sonar-scanner"
                    }
                }
            }
        }

        stage('Docker Image Build') {
            steps {
                echo "Building Docker image ${IMAGE_NAME}:${IMAGE_TAG}"

                sh '''
                    export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

                    echo "Docker version:"
                    docker --version

                    docker build -t ${IMAGE_NAME}:${IMAGE_TAG} .
                    docker image inspect ${IMAGE_NAME}:${IMAGE_TAG}
                '''
            }
        }

        stage('Trivy Image Scan') {
            steps {
                echo "Scanning Docker image ${IMAGE_NAME}:${IMAGE_TAG}"

                sh '''
                    export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

                    echo "Trivy version:"
                    trivy --version

                    echo "Scanning ${IMAGE_NAME}:${IMAGE_TAG}"

                    trivy image \
                       --severity HIGH,CRITICAL \
                       --ignore-unfixed \
                       --exit-code 1 \
                       --skip-files "/usr/local/lib/python3.11/site-packages/pip/_vendor/bom.cdx.json" \
                       ${IMAGE_NAME}:${IMAGE_TAG}
                '''
            }
        }
    }
}