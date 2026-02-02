#!/bin/bash
# Ensure kubectl is configured to target your cluster

echo "Creating argocd namespace..."
kubectl create namespace argocd || true # || true to avoid error if namespace already exists

echo "Applying ArgoCD manifests..."
# For basic installation:
# Using the stable manifest. Ensure you have internet access from where this script is run.
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
# Consider downloading this manifest locally (vendoring) for more control and offline installs in the future.

# For High Availability installation (more robust for production):
# kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/ha/install.yaml

echo "Waiting for ArgoCD core components to be ready..."

# Wait for argocd-server (Deployment)
echo "Waiting for argocd-server deployment..."
kubectl wait --for=condition=Available deployment/argocd-server -n argocd --timeout=300s

# Wait for argocd-repo-server (Deployment)
echo "Waiting for argocd-repo-server deployment..."
kubectl wait --for=condition=Available deployment/argocd-repo-server -n argocd --timeout=300s

# Wait for argocd-application-controller (StatefulSet)
echo "Waiting for argocd-application-controller statefulset (pod)..."

kubectl wait --for=condition=Ready pod -l app.kubernetes.io/name=argocd-application-controller -n argocd --timeout=300s


echo "ArgoCD core components are up!"
echo "Note: Other components like dex-server, notifications-controller, applicationset-controller might still be starting."
echo "You can check their status with: kubectl get pods -n argocd -w"

# Optional: Retrieve initial admin password (only first time, then change it)
echo "To get the initial admin password (once pods are fully ready):"
echo "kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
echo "Then port-forward to access the UI: kubectl port-forward svc/argocd-server -n argocd 8080:443"
# Note: The `argocd` CLI can also be used if installed: `argocd admin initial-password -n argocd`