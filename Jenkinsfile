pipeline {
    agent any

    environment {
        IMAGE_NAME = 'flask-test'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Tests') {
            steps {
                sh 'docker build -f Dockerfile.test -t $IMAGE_NAME-tests:$BUILD_NUMBER .'
                sh 'docker run --rm $IMAGE_NAME-tests:$BUILD_NUMBER'
            }
        }

        stage('Build image') {
            steps {
                sh 'docker build --no-cache --pull -t $IMAGE_NAME:$BUILD_NUMBER .'
            }
        }

        stage('Scan config (Trivy)') {
            steps {
                sh 'mkdir -p reports'
                sh 'trivy config --skip-dirs tests/cas-vulnerables --skip-dirs tests/cas-ia --format json --output reports/trivy-config.json .'
                sh 'trivy config --skip-dirs tests/cas-vulnerables --skip-dirs tests/cas-ia --severity HIGH,CRITICAL --exit-code 1 .'
            }
        }

        stage('Demo blocage (Terraform vulnerable)') {
            steps {
                sh 'trivy config --severity HIGH,CRITICAL --format json --output reports/trivy-demo-terraform.json tests/cas-vulnerables/terraform'
                sh '''
                    if trivy config --severity HIGH,CRITICAL --exit-code 1 tests/cas-vulnerables/terraform; then
                        echo "ERREUR: le Terraform vulnerable n'a PAS ete bloque"
                        exit 1
                    else
                        echo "OK: le Terraform vulnerable a bien ete bloque par la politique"
                    fi
                '''
            }
        }

        stage('Scan image (Trivy)') {
            steps {
                sh 'trivy image --severity HIGH,CRITICAL --ignore-unfixed --ignorefile .trivyignore --format json --output reports/trivy-image.json $IMAGE_NAME:$BUILD_NUMBER'
                sh 'trivy image --severity HIGH,CRITICAL --ignore-unfixed --ignorefile .trivyignore --exit-code 1 $IMAGE_NAME:$BUILD_NUMBER'
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: 'reports/*.json', allowEmptyArchive: true
        }
    }
}