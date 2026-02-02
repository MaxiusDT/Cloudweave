#!/bin/bash

# Script to completely uninstall ArgoCD from a Kubernetes cluster.
# It ensures all resources, including the namespace and CRDs, are removed.

# --- Configuration ---
# The namespace where ArgoCD is installed.
ARGOCD_NAMESPACE="argocd"
# The official manifest URL for the version you want to uninstall. 'stable' points to the latest stable release.
# Using the exact same manifest file for uninstallation as for installation is a best practice.
ARGOCD_MANIFEST_URL="https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml"


# --- Functions ---

# Function to print colored messages
print_info() {
    # Blue color for info
    echo -e "\033[34m[INFO]\033[0m $1"
}

print_success() {
    # Green color for success
    echo -e "\033[32m[SUCCESS]\033[0m $1"
}

print_warning() {
    # Yellow color for warning
    echo -e "\033[33m[WARNING]\033[0m $1"
}

print_error() {
    # Red color for error
    echo -e "\033[31m[ERROR]\033[0m $1"
}


# --- Main Logic ---

print_info "Starting the uninstallation process for ArgoCD in namespace '${ARGOCD_NAMESPACE}'."

# Step 1: Attempt to gracefully delete ArgoCD resources using the manifest.
# This helps trigger any finalizers and cleanup logic defined in the manifests.
# We use '|| true' to prevent the script from exiting if kubectl fails (e.g., if resources or namespace are already gone).
print_info "Attempting to delete ArgoCD resources using the official manifest..."
if kubectl get namespace "${ARGOCD_NAMESPACE}" > /dev/null 2>&1; then
    kubectl delete -n "${ARGOCD_NAMESPACE}" -f "${ARGOCD_MANIFEST_URL}" --ignore-not-found=true --wait=false || true
    print_info "Deletion command sent. Note: This may take a moment."
else
    print_warning "Namespace '${ARGOCD_NAMESPACE}' not found. Skipping resource deletion from manifest."
fi

# Step 2: Delete the entire namespace.
# This is a forceful way to ensure all ArgoCD-related objects, including CRDs, secrets, and configmaps, are removed.
print_info "Deleting the '${ARGOCD_NAMESPACE}' namespace to remove all remaining resources..."
kubectl delete namespace "${ARGOCD_NAMESPACE}" --ignore-not-found=true

# Step 3: Wait and verify that the namespace is terminated.
print_info "Waiting for the '${ARGOCD_NAMESPACE}' namespace to be completely terminated..."

# Loop for up to 2 minutes (120 seconds) checking for the namespace's existence.
for i in {1..60}; do
    if ! kubectl get namespace "${ARGOCD_NAMESPACE}" > /dev/null 2>&1; then
        print_success "ArgoCD namespace '${ARGOCD_NAMESPACE}' has been successfully deleted."
        echo ""
        print_success "ArgoCD has been completely uninstalled from the cluster."
        exit 0
    fi
    echo -n "."
    sleep 2
done

echo "" # Newline after the dots
print_error "The namespace '${ARGOCD_NAMESPACE}' is still terminating after 2 minutes."
print_warning "It might be stuck on finalizers. You may need to manually investigate with:"
print_warning "kubectl api-resources --verbs=list --namespaced -o name | xargs -n 1 kubectl get --show-kind --ignore-not-found -n ${ARGOCD_NAMESPACE}"
exit 1