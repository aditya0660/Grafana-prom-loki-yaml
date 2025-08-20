#!/bin/bash

echo "🚀 Deploying Kubernetes Monitoring Stack with Grafana on Port 80..."
echo "=================================================================="

# Create namespace
echo "📁 Creating monitoring namespace..."
kubectl apply -f 01-namespace.yaml

# Install EBS CSI Driver
echo "🔌 Installing AWS EBS CSI Driver..."
kubectl apply -k "github.com/kubernetes-sigs/aws-ebs-csi-driver/deploy/kubernetes/overlays/stable/?ref=release-1.28"

# Wait for EBS CSI Driver to be ready
echo "⏳ Waiting for EBS CSI Driver to be ready..."
kubectl wait --for=condition=ready pod -l app=ebs-csi-node -n kube-system --timeout=300s

# Create StorageClass
echo "💾 Creating StorageClass..."
kubectl apply -f 02-storage-class.yaml

# Create Static PersistentVolumes
echo "💾 Creating Static PersistentVolumes..."
kubectl apply -f 02a-static-persistent-volumes.yaml

# Create Static PersistentVolumeClaims
echo "💾 Creating Static PersistentVolumeClaims..."
kubectl apply -f 03a-static-persistent-volume-claims.yaml

# Wait for PVCs to be bound
echo "⏳ Waiting for PVCs to be bound..."
kubectl wait --for=condition=bound pvc --all -n monitoring --timeout=300s

# Deploy Prometheus components
echo "📊 Deploying Prometheus..."
kubectl apply -f 04-prometheus-rbac.yaml
kubectl apply -f 05-prometheus-configmap.yaml
kubectl apply -f 06-prometheus-rules.yaml
kubectl apply -f 07-prometheus-deployment.yaml
kubectl apply -f 08-prometheus-service.yaml

# Deploy Grafana with Port 80
echo "📈 Deploying Grafana on Port 80..."
kubectl apply -f 09-grafana-configmap.yaml
kubectl apply -f 10-grafana-deployment.yaml
kubectl apply -f 11-grafana-services-port80.yaml

# Deploy Loki
echo "📝 Deploying Loki..."
kubectl apply -f 12-loki-configmap.yaml
kubectl apply -f 13-loki-deployment.yaml
kubectl apply -f 14-loki-service.yaml

# Deploy AlertManager
echo "🚨 Deploying AlertManager..."
kubectl apply -f 19-alertmanager-configmap.yaml
kubectl apply -f 20-alertmanager-deployment.yaml
kubectl apply -f 21-alertmanager-service.yaml

# Deploy Promtail
echo "🔍 Deploying Promtail..."
kubectl apply -f 15-promtail-configmap.yaml
kubectl apply -f 16-promtail-daemonset.yaml

# Deploy Node Exporter
echo "🖥️ Deploying Node Exporter..."
kubectl apply -f 17-node-exporter-daemonset.yaml

# Deploy Kube State Metrics
echo "�� Deploying Kube State Metrics..."
kubectl apply -f 18-kube-state-metrics.yaml

# Wait for all components to be ready
echo "⏳ Waiting for all components to be ready..."
kubectl wait --for=condition=ready pod -l app=prometheus -n monitoring --timeout=300s
kubectl wait --for=condition=ready pod -l app=grafana -n monitoring --timeout=300s
kubectl wait --for=condition=ready pod -l app=loki -n monitoring --timeout=300s
kubectl wait --for=condition=ready pod -l app=alertmanager -n monitoring --timeout=300s
kubectl wait --for=condition=ready pod -l app=kube-state-metrics -n monitoring --timeout=300s

echo ""
echo "✅ Monitoring Stack Deployment Complete with Grafana on Port 80!"
echo "=================================================================="
echo ""
echo "📊 Access Information:"
echo "   Grafana Dashboard: http://$(curl -s ifconfig.me)"
echo "   AlertManager: http://$(curl -s ifconfig.me):30001"
echo "   Username: admin"
echo "   Password: admin"
echo ""
echo "💾 Volume Mapping:"
echo "   Grafana: vol-05349751f06b5fc63 (10GB)"
echo "   Prometheus: vol-075579f920eb1f56d (10GB)"
echo "   Loki: vol-0b194ae749a30b74f (10GB)"
echo "   AlertManager: vol-0de83cdc4896c8e9d (10GB)"
echo ""
echo "🔍 Check Status:"
echo "   kubectl get pods -n monitoring"
echo "   kubectl get pv"
echo "   kubectl get pvc -n monitoring"
echo "   kubectl get svc -n monitoring"
