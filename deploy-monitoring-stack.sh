#!/bin/bash

echo "🚀 Deploying Kubernetes Monitoring Stack..."
echo "=========================================="

# Create namespace
echo "📁 Creating monitoring namespace..."
kubectl apply -f 01-namespace.yaml

# Install EBS CSI Driver
echo "🔌 Installing AWS EBS CSI Driver..."
kubectl apply -k "github.com/kubernetes-sigs/aws-ebs-csi-driver/deploy/kubernetes/overlays/stable/?ref=release-1.28"

# Wait for EBS CSI Driver to be ready
echo "⏳ Waiting for EBS CSI Driver to be ready..."
kubectl wait --for=condition=ready pod -l app=ebs-csi-node -n kube-system --timeout=300s

# Create StorageClass and PVCs
echo "💾 Creating StorageClass and PersistentVolumeClaims..."
kubectl apply -f 02-storage-class.yaml
kubectl apply -f 03-persistent-volume-claims.yaml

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

# Deploy Grafana
echo "📈 Deploying Grafana..."
kubectl apply -f 09-grafana-configmap.yaml
kubectl apply -f 10-grafana-deployment.yaml
kubectl apply -f 11-grafana-services.yaml

# Deploy Loki
echo "📝 Deploying Loki..."
kubectl apply -f 12-loki-configmap.yaml
kubectl apply -f 13-loki-deployment.yaml
kubectl apply -f 14-loki-service.yaml

# Deploy Promtail
echo "🔍 Deploying Promtail..."
kubectl apply -f 15-promtail-configmap.yaml
kubectl apply -f 16-promtail-daemonset.yaml

# Deploy Node Exporter
echo "🖥️ Deploying Node Exporter..."
kubectl apply -f 17-node-exporter-daemonset.yaml

# Deploy Kube State Metrics
echo "📋 Deploying Kube State Metrics..."
kubectl apply -f 18-kube-state-metrics.yaml

# Wait for all components to be ready
echo "⏳ Waiting for all components to be ready..."
kubectl wait --for=condition=ready pod -l app=prometheus -n monitoring --timeout=300s
kubectl wait --for=condition=ready pod -l app=grafana -n monitoring --timeout=300s
kubectl wait --for=condition=ready pod -l app=loki -n monitoring --timeout=300s
kubectl wait --for=condition=ready pod -l app=kube-state-metrics -n monitoring --timeout=300s

echo ""
echo "✅ Monitoring Stack Deployment Complete!"
echo "========================================"
echo ""
echo "📊 Access Information:"
echo "   Grafana Dashboard: http://$(curl -s ifconfig.me):30000"
echo "   Username: admin"
echo "   Password: admin"
echo ""
echo "�� Check Status:"
echo "   kubectl get pods -n monitoring"
echo "   kubectl get svc -n monitoring"
echo ""
echo "📝 Logs:"
echo "   kubectl logs -f deployment/grafana -n monitoring"
echo "   kubectl logs -f deployment/prometheus -n monitoring"
echo "   kubectl logs -f deployment/loki -n monitoring"
