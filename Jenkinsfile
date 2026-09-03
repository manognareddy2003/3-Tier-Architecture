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
    }
}