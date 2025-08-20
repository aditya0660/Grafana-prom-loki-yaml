#!/bin/bash

# Kubernetes Master Node Installation Script for Ubuntu 24.04
# This script installs and configures a complete Kubernetes master node

set -e

echo "=========================================="
echo "Kubernetes Master Node Installation"
echo "=========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   log_error "This script must be run as root"
   exit 1
fi

log_info "Step 1: System preparation and updates"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get upgrade -y
apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release software-properties-common

log_info "Step 2: Disable swap (required for Kubernetes)"
swapoff -a
sed -i '/ swap / s/^\(.*\)$/#\1/g' /etc/fstab

log_info "Step 3: Configure kernel modules and sysctl"
cat <<EOF | tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF

modprobe overlay
modprobe br_netfilter

cat <<EOF | tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF

sysctl --system

log_info "Step 4: Installing containerd"
apt-get update -y
apt-get install -y containerd

# Configure containerd
mkdir -p /etc/containerd
containerd config default | tee /etc/containerd/config.toml

# Enable SystemdCgroup
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml

systemctl restart containerd
systemctl enable containerd

log_info "Step 5: Installing Kubernetes components"
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.28/deb/Release.key | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.28/deb/ /' | tee /etc/apt/sources.list.d/kubernetes.list

apt-get update -y
apt-get install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl

systemctl enable kubelet

log_info "Step 6: Initializing Kubernetes cluster"
# Get the primary IP address
PRIMARY_IP=$(ip route get 8.8.8.8 | awk '{print $7; exit}')
log_info "Using IP address: $PRIMARY_IP"

# Initialize the cluster
kubeadm init --apiserver-advertise-address=$PRIMARY_IP --pod-network-cidr=10.244.0.0/16 --service-cidr=10.96.0.0/12

log_info "Step 7: Setting up kubectl for root user"
mkdir -p /root/.kube
cp -i /etc/kubernetes/admin.conf /root/.kube/config
chown root:root /root/.kube/config

log_info "Step 8: Installing Flannel CNI"
kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml

log_info "Step 9: Allow scheduling on master node (single-node cluster)"
kubectl taint nodes --all node-role.kubernetes.io/control-plane-

log_info "Step 10: Installing Helm"
curl https://baltocdn.com/helm/signing.asc | gpg --dearmor | tee /usr/share/keyrings/helm.gpg > /dev/null
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/helm.gpg] https://baltocdn.com/helm/stable/debian/ all main" | tee /etc/apt/sources.list.d/helm-stable-debian.list
apt-get update -y
apt-get install -y helm

log_info "Step 11: Installing metrics-server"
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

# Patch metrics-server for single-node setup
kubectl patch deployment metrics-server -n kube-system --type='json' -p='[{"op": "add", "path": "/spec/template/spec/containers/0/args/-", "value": "--kubelet-insecure-tls"}]'

log_info "Step 12: Creating monitoring namespace"
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -

log_info "Step 13: Waiting for all pods to be ready"
sleep 30
kubectl wait --for=condition=Ready pods --all -n kube-system --timeout=300s

log_info "Step 14: Cluster status"
kubectl get nodes -o wide
kubectl get pods -A

log_info "Step 15: Creating join command for worker nodes"
JOIN_COMMAND=$(kubeadm token create --print-join-command)
echo "=========================================="
echo "KUBERNETES MASTER INSTALLATION COMPLETE!"
echo "=========================================="
echo ""
echo "Cluster Information:"
echo "- Master IP: $PRIMARY_IP"
echo "- Kubernetes Version: $(kubectl version --short --client)"
echo "- CNI: Flannel"
echo "- Container Runtime: containerd"
echo ""
echo "To join worker nodes to this cluster, run the following command on each worker:"
echo "$JOIN_COMMAND"
echo ""
echo "To access the cluster from another machine:"
echo "1. Copy /etc/kubernetes/admin.conf to ~/.kube/config on the client machine"
echo "2. Update the server IP in the config file to: https://$PRIMARY_IP:6443"
echo ""
echo "Useful commands:"
echo "- kubectl get nodes"
echo "- kubectl get pods -A"
echo "- kubectl cluster-info"
echo ""
log_info "Installation completed successfully!"

# Save join command to file
echo "$JOIN_COMMAND" > /root/k8s-join-command.sh
chmod +x /root/k8s-join-command.sh
log_info "Join command saved to /root/k8s-join-command.sh"

# Create a simple test deployment
log_info "Step 16: Creating test deployment"
cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-test
  namespace: default
spec:
  replicas: 2
  selector:
    matchLabels:
      app: nginx-test
  template:
    metadata:
      labels:
        app: nginx-test
    spec:
      containers:
      - name: nginx
        image: nginx:latest
        ports:
        - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: nginx-test-service
  namespace: default
spec:
  selector:
    app: nginx-test
  ports:
  - port: 80
    targetPort: 80
  type: ClusterIP
EOF

log_info "Test deployment created. Check with: kubectl get pods"
echo "=========================================="
echo "Ready to deploy your monitoring stack!"
echo "=========================================="