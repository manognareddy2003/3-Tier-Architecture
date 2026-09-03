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

        stage('Install Backend Dependencies') {
            steps {
                echo 'Creating Python environment and installing dependencies'

                sh '''
                    rm -rf .venv-ci
                    python3 -m venv .venv-ci
                    . .venv-ci/bin/activate
                    python -m pip install --upgrade pip
                    pip install -r backend/requirements.txt
                '''
            }
        }

        stage('Unit Tests') {
            steps {
                echo 'Running backend unit tests'

                sh '''
                    . .venv-ci/bin/activate
                    cd backend
                    python -m unittest test_app.py
                '''
            }
        }
    }
}