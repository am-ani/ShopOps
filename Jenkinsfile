// Build -> Trivy scan -> Push ECR -> Deploy EKS (ui microservice)
pipeline {
  agent any
  environment {
    AWS_REGION  = 'us-east-1'
    AWS_ACCOUNT = sh(script: "aws sts get-caller-identity --query Account --output text", returnStdout: true).trim()
    REGISTRY    = "${AWS_ACCOUNT}.dkr.ecr.${AWS_REGION}.amazonaws.com"
    ECR_REPO    = "${REGISTRY}/retail-ui"
    CLUSTER     = 'eks-shopops'
    // /tmp is a small RAM disk on Amazon Linux 2023: Trivy and Docker must use the big disk
    TMPDIR      = '/var/lib/jenkins/tmp'
  }
  stages {
    stage('Build Docker Image') {
      steps { sh "docker build -t ${ECR_REPO}:${BUILD_NUMBER} src/ui" }
    }
    stage('Trivy Security Scan') {
      steps { sh "trivy image --scanners vuln --severity HIGH,CRITICAL --exit-code 0 ${ECR_REPO}:${BUILD_NUMBER}" }
    }
    stage('Push to Amazon ECR') {
      steps {
        sh """
          aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${REGISTRY}
          docker push ${ECR_REPO}:${BUILD_NUMBER}
        """
      }
    }
    stage('Deploy to Amazon EKS') {
      steps {
        // Kubeconfig of the 'jenkins-deployer' service account (see scripts/jenkins-kubeconfig.sh),
        // stored as a Jenkins "Secret file" credential. LabRole cannot be used here: the cluster
        // creator in Learner Lab is the voclabs role, so LabRole has no Kubernetes admin rights.
        withCredentials([file(credentialsId: 'kubeconfig-eks', variable: 'KUBECONFIG')]) {
          sh """
            kubectl set image deployment/ui '*=${ECR_REPO}:${BUILD_NUMBER}' -n retail
            kubectl rollout status deployment/ui -n retail --timeout=180s
          """
        }
      }
    }
  }
  post { always { cleanWs() } }
}
