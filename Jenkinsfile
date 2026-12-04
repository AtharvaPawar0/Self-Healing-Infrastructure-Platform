pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
    }

    parameters {
        booleanParam(
            name: 'VERIFY_AWS_IDENTITY',
            defaultValue: false,
            description: 'Verify AWS credentials without deploying'
        )
        booleanParam(
            name: 'DEPLOY_TO_EC2',
            defaultValue: false,
            description: 'Deploy the new image to EC2 servers'
        )
    }

    environment {
        IMAGE_NAME = 'atharvapawar24/self-healing-app'
        AWS_DEFAULT_REGION = 'ap-south-1'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Validate Application') {
            steps {
                sh '''
                    python3 -m py_compile application/app.py
                    echo "Python syntax validation passed"
                '''
            }
        }

        stage('Build Docker Image') {
            steps {
                script {
                    env.IMAGE_TAG = "build-${BUILD_NUMBER}"
                }
                sh '''
                    docker build \
                        -t ${IMAGE_NAME}:${IMAGE_TAG} \
                        ./application
                '''
            }
        }

        stage('Push to Docker Hub') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'self-healing-dockerhub',
                        usernameVariable: 'DOCKERHUB_USERNAME',
                        passwordVariable: 'DOCKERHUB_TOKEN'
                    )
                ]) {
                    sh '''
                        set +x
                        export DOCKER_CONFIG=$(mktemp -d)
                        trap 'rm -rf "$DOCKER_CONFIG"' EXIT

                        printf '%s' "$DOCKERHUB_TOKEN" |
                            docker login -u "$DOCKERHUB_USERNAME" --password-stdin

                        docker push ${IMAGE_NAME}:${IMAGE_TAG}
                    '''
                }
            }
        }

        stage('Verify AWS Identity') {
            when {
                expression { params.VERIFY_AWS_IDENTITY }
            }
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'self-healing-aws-credentials',
                        usernameVariable: 'AWS_ACCESS_KEY_ID',
                        passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                    )
                ]) {
                    sh '''
                        aws sts get-caller-identity
                    '''
                }
            }
        }

        stage('Deploy to EC2') {
            when {
                expression {
                    params.DEPLOY_TO_EC2 ||
                    !currentBuild.getBuildCauses('com.cloudbees.jenkins.GitHubPushCause').isEmpty()
                }
            }
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'self-healing-aws-credentials',
                        usernameVariable: 'AWS_ACCESS_KEY_ID',
                        passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                    ),
                    sshUserPrivateKey(
                        credentialsId: 'self-healing-ec2-ssh',
                        keyFileVariable: 'SSH_KEY',
                        usernameVariable: 'SSH_USER'
                    )
                ]) {
                    dir('ansible') {
                        sh '''
                            ansible-playbook \
                                -i inventories/aws_ec2.yml \
                                playbooks/deploy_app.yml \
                                -e "app_image=${IMAGE_NAME}:${IMAGE_TAG}" \
                                -e "ansible_ssh_private_key_file=${SSH_KEY}" \
                                -e "ansible_user=${SSH_USER}"
                        '''
                    }
                }
            }
        }
    }

    post {
        success {
            echo 'Self-Healing Platform pipeline completed successfully.'
        }
        failure {
            echo 'Pipeline failed. Check the Jenkins console output.'
        }
    }
}
