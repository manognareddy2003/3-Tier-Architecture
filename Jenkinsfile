pipeline {
    agent any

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
    }
}