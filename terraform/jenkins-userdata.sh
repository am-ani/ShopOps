#!/bin/bash
# Installs Java, Jenkins, Docker, Trivy, kubectl, helm on Amazon Linux 2023
set -eux
# 2 GB swap: the Java image build can exceed the 2 GB RAM of a t3.small
fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
echo '/swapfile none swap sw 0 0' >> /etc/fstab
dnf update -y
dnf install -y docker git fontconfig java-21-amazon-corretto
systemctl enable --now docker

curl -fsSL -o /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
dnf install -y jenkins
usermod -aG docker jenkins

# /tmp is a small RAM disk on Amazon Linux 2023: give Jenkins and its tools a temp folder on the big disk
mkdir -p /var/lib/jenkins/tmp && chown jenkins:jenkins /var/lib/jenkins/tmp
mkdir -p /etc/systemd/system/jenkins.service.d
printf '[Service]\nEnvironment="JAVA_OPTS=-Djava.io.tmpdir=/var/lib/jenkins/tmp"\n' > /etc/systemd/system/jenkins.service.d/tmp.conf

cat > /etc/yum.repos.d/trivy.repo <<'REPO'
[trivy]
name=Trivy repository
baseurl=https://aquasecurity.github.io/trivy-repo/rpm/releases/$basearch/
gpgcheck=0
enabled=1
REPO
dnf install -y trivy

KV=$(curl -L -s https://dl.k8s.io/release/stable.txt)
curl -L -o /usr/local/bin/kubectl "https://dl.k8s.io/release/$KV/bin/linux/amd64/kubectl"
chmod +x /usr/local/bin/kubectl
curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

systemctl enable --now jenkins
