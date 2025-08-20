# Kubernetes Monitoring Stack Deployment Order (Port 80 + Static EBS Volumes)

## 📋 Deployment Sequence

Deploy the monitoring stack components in the following order:

### 1. Foundation
```bash
kubectl apply -f 01-namespace.yaml
```

### 2. Storage Setup
```bash
kubectl apply -f 02-storage-class.yaml
kubectl apply -f 02a-static-persistent-volumes.yaml
kubectl apply -f 03a-static-persistent-volume-claims.yaml
```

### 3. Prometheus Stack
```bash
kubectl apply -f 04-prometheus-rbac.yaml
kubectl apply -f 05-prometheus-configmap.yaml
kubectl apply -f 06-prometheus-rules.yaml
kubectl apply -f 07-prometheus-deployment.yaml
kubectl apply -f 08-prometheus-service.yaml
```

### 4. Grafana (Port 80)
```bash
kubectl apply -f 09-grafana-configmap.yaml
kubectl apply -f 10-grafana-deployment.yaml
kubectl apply -f 11-grafana-services-port80.yaml
```

### 5. Loki (Log Aggregation)
```bash
kubectl apply -f 12-loki-configmap.yaml
kubectl apply -f 13-loki-deployment.yaml
kubectl apply -f 14-loki-service.yaml
```

### 6. AlertManager
```bash
kubectl apply -f 19-alertmanager-configmap.yaml
kubectl apply -f 20-alertmanager-deployment.yaml
kubectl apply -f 21-alertmanager-service.yaml
```

### 7. Promtail (Log Collection)
```bash
kubectl apply -f 15-promtail-configmap.yaml
kubectl apply -f 16-promtail-daemonset.yaml
```

### 8. Metrics Collection
```bash
kubectl apply -f 17-node-exporter-daemonset.yaml
kubectl apply -f 18-kube-state-metrics.yaml
```

## 🚀 Quick Deploy

Use the automated script for port 80:
```bash
chmod +x deploy-monitoring-stack-port80.sh
./deploy-monitoring-stack-port80.sh
```

## 💾 Volume Mapping

- **Grafana**: vol-05349751f06b5fc63 (10GB)
- **Prometheus**: vol-075579f920eb1f56d (10GB)  
- **Loki**: vol-0b194ae749a30b74f (10GB)
- **AlertManager**: vol-0de83cdc4896c8e9d (10GB)

## ✅ Verification Commands

```bash
# Check all pods
kubectl get pods -n monitoring

# Check services
kubectl get svc -n monitoring

# Check PVCs
kubectl get pvc -n monitoring

# Check PVs
kubectl get pv

# Check logs
kubectl logs -f deployment/grafana -n monitoring
kubectl logs -f deployment/prometheus -n monitoring
kubectl logs -f deployment/loki -n monitoring
kubectl logs -f deployment/alertmanager -n monitoring
```

## 🌐 Access URLs

- **Grafana Dashboard**: http://YOUR_MASTER_IP (Port 80 - no port needed!)
- **AlertManager**: http://YOUR_MASTER_IP:30001
- **Prometheus**: http://prometheus.monitoring.svc.cluster.local:9090
- **Loki**: http://loki.monitoring.svc.cluster.local:3100

## 🔑 Default Credentials

- **Grafana**: admin/admin
- **Prometheus**: No authentication required
- **Loki**: No authentication required
- **AlertManager**: No authentication required

## 📊 Data Sources

Grafana is pre-configured with:
- Prometheus (metrics)
- Loki (logs)

## 🗄️ Storage

All components use your specific 10GB EBS volumes:
- **Grafana**: vol-05349751f06b5fc63
- **Prometheus**: vol-075579f920eb1f56d
- **Loki**: vol-0b194ae749a30b74f
- **AlertManager**: vol-0de83cdc4896c8e9d

## 🔧 Troubleshooting

If pods are in Pending state:
1. Check PVC status: `kubectl get pvc -n monitoring`
2. Check PV status: `kubectl get pv`
3. Check EBS CSI driver: `kubectl get pods -n kube-system | grep ebs`
4. Check events: `kubectl get events -n monitoring`

If pods are in CrashLoopBackOff:
1. Check logs: `kubectl logs <pod-name> -n monitoring`
2. Check security context and permissions
3. Verify ConfigMap configurations

## ⚠️ Important Notes

- **Port 80 requires root privileges** - The NodePort service maps port 80
- **Make sure port 80 is open** in your security groups
- **Grafana will be accessible without specifying a port** in the URL
