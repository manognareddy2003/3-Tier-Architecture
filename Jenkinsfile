pipeline {
    agent any

    environment {
        IMAGE_NAME = '3-tier-backend'
        IMAGE_TAG = "ci-${BUILD_NUMBER}"

        HARBOR_HOST = 'demo.goharbor.io'
        REGISTRY_IMAGE = 'demo.goharbor.io/midhtech-3-tier/3-tier-backend'
    }

    stages {

        stage('Verify Jenkins') {
            steps {
                echo "Jenkins pipeline started successfully"

                sh '''
                    echo "Workspace:"
                    pwd

                    echo "Python version:"
                    python3 --version
                '''
            }
        }

        stage('Unit Tests') {
            steps {
                echo "Running backend unit tests"

                sh '''
                    cd backend

                    if [ ! -d "venv" ]; then
                        python3 -m venv venv
                    fi

                    . venv/bin/activate

                    python -m pip install --upgrade pip
                    pip install -r requirements.txt
                    python -m pip install pytest

                    python -m pytest -v
                '''
            }
        }

        stage('SonarQube Analysis') {
            steps {
                echo "Running SonarQube code analysis"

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
                    /usr/local/bin/docker --version

                    /usr/local/bin/docker build \
                        -t ${IMAGE_NAME}:${IMAGE_TAG} .

                    /usr/local/bin/docker image inspect \
                        ${IMAGE_NAME}:${IMAGE_TAG}
                '''
            }
        }

        stage('Trivy Image Scan') {
            steps {
                echo "Scanning Docker image ${IMAGE_NAME}:${IMAGE_TAG}"

                sh '''
                    export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

                    echo "Trivy version:"
                    trivy --version

                    trivy image \
                        --severity HIGH,CRITICAL \
                        --ignore-unfixed \
                        --exit-code 1 \
                        --skip-files "/usr/local/lib/python3.11/site-packages/pip/_vendor/bom.cdx.json" \
                        ${IMAGE_NAME}:${IMAGE_TAG}
                '''
            }
        }

        stage('Publish Image to Harbor') {
            steps {
                echo "Publishing Docker image to Harbor Registry"

                withCredentials([
                    usernamePassword(
                        credentialsId: 'harbor-registry-creds',
                        usernameVariable: 'HARBOR_USERNAME',
                        passwordVariable: 'HARBOR_PASSWORD'
                    )
                ]) {

                    sh '''
                        export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

                        echo "$HARBOR_PASSWORD" | /usr/local/bin/docker login \
                            ${HARBOR_HOST} \
                            -u "$HARBOR_USERNAME" \
                            --password-stdin

                        echo "Tagging image for Harbor..."

                        /usr/local/bin/docker tag \
                            ${IMAGE_NAME}:${IMAGE_TAG} \
                            ${REGISTRY_IMAGE}:${IMAGE_TAG}

                        echo "Pushing image to Harbor..."

                        /usr/local/bin/docker push \
                            ${REGISTRY_IMAGE}:${IMAGE_TAG}

                        echo "Logging out of Harbor..."

                        /usr/local/bin/docker logout \
                            ${HARBOR_HOST}
                    '''
                }
            }
        }
    }

    post {
        success {
            echo "CI pipeline completed successfully."
            echo "Harbor image: ${REGISTRY_IMAGE}:${IMAGE_TAG}"
        }

        failure {
            echo "CI pipeline failed. Check the stage above for the error."
        }
    }
}