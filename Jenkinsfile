pipeline {
    agent any

    environment {
        BACKEND_IMAGE = '3-tier-backend'
        FRONTEND_IMAGE = '3-tier-frontend'
        IMAGE_TAG = "ci-${BUILD_NUMBER}"
    }

    stages {

        stage('Verify Jenkins') {
            steps {
                echo 'Jenkins pipeline started successfully'

                sh '''
                    echo "Current directory:"
                    pwd

                    echo "Git version:"
                    git --version

                    echo "Python version:"
                    python3 --version

                    echo "Docker version:"
                    export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
                    docker --version

                    echo "Trivy version:"
                    trivy --version
                '''
            }
        }

        stage('Unit Tests') {
            steps {
                echo 'Running backend unit tests'

                sh '''
                    python3 -m venv .venv-ci

                    . .venv-ci/bin/activate

                    pip install --upgrade pip

                    pip install -r backend/requirements.txt

                    cd backend

                    python -m unittest test_app.py
                '''
            }
        }

        stage('SonarQube Analysis') {
            steps {
                echo 'Running SonarQube analysis'

                script {
                    def scannerHome = tool 'SonarScanner'

                    withSonarQubeEnv('SonarQube') {
                        sh """
                            ${scannerHome}/bin/sonar-scanner
                        """
                    }
                }
            }
        }

        stage('Build Backend Image') {
            steps {
                echo "Building backend Docker image ${BACKEND_IMAGE}:${IMAGE_TAG}"

                sh '''
                    export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

                    docker build \
                        -t ${BACKEND_IMAGE}:${IMAGE_TAG} \
                        -f Dockerfile \
                        .

                    docker image inspect ${BACKEND_IMAGE}:${IMAGE_TAG}
                '''
            }
        }

        stage('Build Frontend Image') {
            steps {
                echo "Building frontend Docker image ${FRONTEND_IMAGE}:${IMAGE_TAG}"

                sh '''
                    export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

                    docker build \
                        -t ${FRONTEND_IMAGE}:${IMAGE_TAG} \
                        -f frontend/Dockerfile \
                        frontend

                    docker image inspect ${FRONTEND_IMAGE}:${IMAGE_TAG}
                '''
            }
        }

        stage('Trivy Backend Scan') {
            steps {
                echo "Scanning backend image ${BACKEND_IMAGE}:${IMAGE_TAG}"

                sh '''
                    export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

                   trivy image \
                     --severity HIGH,CRITICAL \
                     --ignore-unfixed \
                     --exit-code 1 \
                     --skip-files "/usr/local/lib/python3.11/site-packages/pip/_vendor/bom.cdx.json" \
                     ${BACKEND_IMAGE}:${IMAGE_TAG}
                '''
            }
        }

        stage('Trivy Frontend Scan') {
            steps {
                echo "Scanning frontend image ${FRONTEND_IMAGE}:${IMAGE_TAG}"

                sh '''
                    export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

                    trivy image \
                        --severity HIGH,CRITICAL \
                        --ignore-unfixed \
                        --exit-code 1 \
                        ${FRONTEND_IMAGE}:${IMAGE_TAG}
                '''
            }
        }

        stage('Verify Docker Images') {
            steps {
                echo 'Verifying Docker images'

                sh '''
                    export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

                    echo "Backend image:"
                    docker images ${BACKEND_IMAGE}:${IMAGE_TAG}

                    echo "Frontend image:"
                    docker images ${FRONTEND_IMAGE}:${IMAGE_TAG}
                '''
            }
        }
        stage('Deploy Application') {
            steps {
                echo 'Updating the existing 3-tier-architecture stack'

                sh '''
                    export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

                    docker compose -p 3-tier-architecture up -d --build
                '''
            }
        }

        stage('Verify Deployment') {
            steps {
                echo 'Verifying deployed application'

                sh '''
                    export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

                    echo "Checking containers..."
                docker compose -p 3-tier-architecture ps

                    echo "Checking backend health..."
                    curl --fail http://127.0.0.1:5001/api/health

                    echo "Checking frontend..."
                    curl --fail http://127.0.0.1:5173
                '''
            }
        }
    }

    post {

        success {
            echo 'Pipeline completed successfully'

            sh '''
                export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

                echo "Backend image created:"
                docker images ${BACKEND_IMAGE}:${IMAGE_TAG}

                echo "Frontend image created:"
                docker images ${FRONTEND_IMAGE}:${IMAGE_TAG}
            '''
        }

        failure {
            echo 'Pipeline failed. Check the failed stage and Console Output.'
        }

        always {
            echo "Pipeline finished for build ${BUILD_NUMBER}"
        }
    }
}
