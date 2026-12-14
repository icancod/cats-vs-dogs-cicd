
pipeline {
    agent any

    options {
        timestamps()
        timeout(time: 20, unit: 'MINUTES')
        disableConcurrentBuilds()
    }

    environment {
        DOCKERHUB_REPO = 'sachindev404/cats-vs-dogs'
        KUBECONFIG = '/var/jenkins_home/.kube/config'
        TEST_CONTAINER = "cats-vs-dogs-test-${BUILD_NUMBER}"
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm

                script {
                    env.IMAGE_TAG = sh(
                        script: 'git rev-parse --short=12 HEAD',
                        returnStdout: true
                    ).trim()

                    env.IMAGE = "${DOCKERHUB_REPO}:${IMAGE_TAG}"
                }

                echo "Image to build: ${IMAGE}"
            }
        }

        stage('Build Docker Image') {
            steps {
                sh '''
                    set -eu

                    docker build \
                      --build-arg APP_VERSION="$IMAGE_TAG" \
                      -t "$IMAGE" \
                      -f Dockerfile app/
                '''
            }
        }

        stage('Automated Tests') {
            steps {
                sh '''
                    set -eu

                    docker rm -f "$TEST_CONTAINER" 2>/dev/null || true

                    docker run -d \
                      --name "$TEST_CONTAINER" \
                      -e APP_VERSION="$IMAGE_TAG" \
                      "$IMAGE"

                    echo "Waiting for application startup..."

                    READY=0

                    for i in $(seq 1 20); do
                        if docker exec "$TEST_CONTAINER" python -c \
                          "import urllib.request; urllib.request.urlopen('http' + '://' + '127.0.0.1:8080/healthz', timeout=2)" \
                          >/dev/null 2>&1; then
                            READY=1
                            break
                        fi

                        sleep 2
                    done

                    if [ "$READY" -ne 1 ]; then
                        docker logs "$TEST_CONTAINER"
                        echo "Application failed to start"
                        exit 1
                    fi

                    docker exec "$TEST_CONTAINER" python -c '
import os
import json
import urllib.request

base = "http" + "://" + "127.0.0.1:8080"

checks = [
    ("/", 200),
    ("/healthz", 200),
    ("/readyz", 200),
    ("/api/info", 200),
    ("/api/results", 200)
]

for path, expected in checks:
    response = urllib.request.urlopen(base + path, timeout=5)
    assert response.status == expected
    print("PASS:", path, response.status)

info = json.loads(
    urllib.request.urlopen(base + "/api/info").read()
)

assert info["version"] == os.environ["APP_VERSION"]
print("PASS: Version", info["version"])

request = urllib.request.Request(
    base + "/api/vote?option=cats",
    method="POST"
)

response = urllib.request.urlopen(request, timeout=5)
assert response.status == 200

print("PASS: Voting API")
print("ALL AUTOMATED TESTS PASSED")
'
                '''
            }
        }

        stage('Push to Docker Hub') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKERHUB_USERNAME',
                        passwordVariable: 'DOCKERHUB_PASSWORD'
                    )
                ]) {
                    sh '''
                        set +x

                        echo "$DOCKERHUB_PASSWORD" | docker login \
                          -u "$DOCKERHUB_USERNAME" \
                          --password-stdin

                        docker push "$IMAGE"

                        docker logout
                    '''
                }
            }
        }

        stage('Deploy to Kubernetes') {
            steps {
                sh '''
                    set -eu

                    kubectl set image deployment/cats-vs-dogs \
                      cats-vs-dogs="$IMAGE"

                    kubectl rollout status deployment/cats-vs-dogs \
                      --timeout=180s
                '''
            }
        }

        stage('Verify Deployment') {
            steps {
                sh '''
                    set -eu

                    echo "===== Deployment ====="
                    kubectl get deployment cats-vs-dogs

                    echo "===== Pods ====="
                    kubectl get pods -l app=cats-vs-dogs

                    echo "===== Application Version ====="

                    POD=$(kubectl get pods \
                      -l app=cats-vs-dogs \
                      -o jsonpath='{.items[0].metadata.name}')

                    kubectl exec "$POD" -- \
                      env EXPECTED_VERSION="$IMAGE_TAG" python -c '
import os
import json
import urllib.request

data = json.loads(
    urllib.request.urlopen(
        "http" + "://" + "127.0.0.1:8080/api/info"
    ).read()
)

print("Running version:", data["version"])

assert data["version"] == os.environ["EXPECTED_VERSION"]

print("DEPLOYMENT VERIFICATION PASSED")
'
                '''
            }
        }
    }

    post {
        always {
            sh '''
                docker rm -f "$TEST_CONTAINER" 2>/dev/null || true
            '''
        }

        success {
            echo 'CI/CD PIPELINE COMPLETED SUCCESSFULLY!'
        }

        failure {
            echo 'CI/CD PIPELINE FAILED. Check the stage logs.'
        }
    }
}
