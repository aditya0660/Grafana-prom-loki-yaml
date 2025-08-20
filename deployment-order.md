# Kubernetes Monitoring Stack Deployment Order

## 📋 Deployment Sequence

Deploy the monitoring stack components in the following order:

### 1. Foundation
```bash
kubectl apply -f 01-namespace.yaml
```

### 2. Storage Setup
```bash
kubectl apply -f 02-storage-class.yaml
kubectl apply -f 03-persistent-volume-claims.yaml
```

### 3. Prometheus Stack
```bash
kubectl apply -f 04-prometheus-rbac.yaml
kubectl apply -f 05-prometheus-configmap.yaml
kubectl apply -f 06-prometheus-rules.yaml
kubectl apply -f 07-prometheus-deployment.yaml
kubectl apply -f 08-prometheus-service.yaml
```

### 4. Grafana
```bash
kubectl apply -f 09-grafana-configmap.yaml
kubectl apply -f 10-grafana-deployment.yaml
kubectl apply -f 11-grafana-services.yaml
```

### 5. Loki (Log Aggregation)
```bash
kubectl apply -f 12-loki-configmap.yaml
kubectl apply -f 13-loki-deployment.yaml
kubectl apply -f 14-loki-service.yaml
```

### 6. Promtail (Log Collection)
```bash
kubectl apply -f 15-promtail-configmap.yaml
kubectl apply -f 16-promtail-daemonset.yaml
```

### 7. Metrics Collection
```bash
kubectl apply -f 17-node-exporter-daemonset.yaml
kubectl apply -f 18-kube-state-metrics.yaml
```

## 🚀 Quick Deploy

Use the automated script:
```bash
chmod +x deploy-monitoring-stack.sh
./deploy-monitoring-stack.sh
```

## ✅ Verification Commands

```bash
# Check all pods
kubectl get pods -n monitoring

# Check services
kubectl get svc -n monitoring

# Check PVCs
kubectl get pvc -n monitoring

# Check logs
kubectl logs -f deployment/grafana -n monitoring
kubectl logs -f deployment/prometheus -n monitoring
kubectl logs -f deployment/loki -n monitoring
```

## 🌐 Access URLs

- **Grafana Dashboard**: http://YOUR_MASTER_IP:30000
- **Prometheus**: http://prometheus.monitoring.svc.cluster.local:9090
- **Loki**: http://loki.monitoring.svc.cluster.local:3100

## 🔑 Default Credentials

- **Grafana**: admin/admin
- **Prometheus**: No authentication required
- **Loki**: No authentication required

## 📊 Data Sources

Grafana is pre-configured with:
- Prometheus (metrics)
- Loki (logs)

## 🗄️ Storage

- **Grafana**: 10Gi EBS volume
- **Prometheus**: 20Gi EBS volume  
- **Loki**: 10Gi EBS volume

## 🔧 Troubleshooting

If pods are in Pending state:
1. Check PVC status: `kubectl get pvc -n monitoring`
2. Check EBS CSI driver: `kubectl get pods -n kube-system | grep ebs`
3. Check events: `kubectl get events -n monitoring`

If pods are in CrashLoopBackOff:
1. Check logs: `kubectl logs <pod-name> -n monitoring`
2. Check security context and permissions
3. Verify ConfigMap configurations
