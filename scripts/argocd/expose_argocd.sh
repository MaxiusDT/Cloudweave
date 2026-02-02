#!/bin/bash

# Script to expose the ArgoCD server using a LoadBalancer service (for MetalLB)
# and display the access URL and initial admin password.

# --- Configuration ---
ARGOCD_NAMESPACE="argocd"
ARGOCD_SERVICE="argocd-server"

# --- Functions for colored output ---
print_info() { echo -e "\033[34m[INFO]\033[0m $1"; }
print_success() { echo -e "\033[32m[SUCCESS]\033[0m $1"; }
print_warning() { echo -e "\033[33m[WARNING]\033[0m $1"; }
print_error() { echo -e "\033[31m[ERROR]\033[0m $1"; }

# --- Prerequisite Checks ---
print_info "Checking prerequisites..."

# Check for kubectl
if ! command -v kubectl &> /dev/null; then
    print_error "kubectl command not found. Please install it and configure access to your cluster."
    exit 1
fi

# Check if ArgoCD namespace exists
if ! kubectl get namespace "$ARGOCD_NAMESPACE" &> /dev/null; then
    print_error "ArgoCD namespace '${ARGOCD_NAMESPACE}' not found. Please install ArgoCD first."
    exit 1
fi
print_success "Prerequisites met."
echo ""


# --- Main Logic ---

# Step 1: Patch the service to type LoadBalancer if it's not already
print_info "Ensuring ArgoCD service is of type LoadBalancer..."
CURRENT_TYPE=$(kubectl get svc "$ARGOCD_SERVICE" -n "$ARGOCD_NAMESPACE" -o jsonpath='{.spec.type}')

if [ "$CURRENT_TYPE" == "LoadBalancer" ]; then
    print_info "Service is already of type LoadBalancer. No changes needed."
else
    kubectl patch svc "$ARGOCD_SERVICE" -n "$ARGOCD_NAMESPACE" -p '{"spec": {"type": "LoadBalancer"}}'
    if [ $? -ne 0 ]; then
        print_error "Failed to patch the service. Please check your permissions."
        exit 1
    fi
    print_info "Service patched successfully. Waiting for MetalLB to assign an IP..."
fi

# Step 2: Wait for the external IP to be assigned
EXTERNAL_IP=""
print_info "Waiting for External IP address..."
for i in {1..30}; do
    EXTERNAL_IP=$(kubectl get svc "$ARGOCD_SERVICE" -n "$ARGOCD_NAMESPACE" -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
    if [ -n "$EXTERNAL_IP" ]; then
        echo "" # Newline after dots
        print_success "External IP assigned by MetalLB: $EXTERNAL_IP"
        break
    fi
    echo -n "."
    sleep 2
done

if [ -z "$EXTERNAL_IP" ]; then
    print_error "Timed out waiting for an External IP."
    print_warning "Please ensure MetalLB is correctly installed and configured with an IP address pool."
    exit 1
fi
echo ""


# Step 3: Get the initial admin password
print_info "Retrieving initial admin password..."
PASSWORD=$(kubectl -n "$ARGOCD_NAMESPACE" get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d)

if [ -z "$PASSWORD" ]; then
    print_warning "Could not retrieve the initial admin password."
    print_warning "It may have been changed and the 'argocd-initial-admin-secret' deleted, which is a good practice."
    PASSWORD="<Password has likely been changed>"
else
    print_success "Initial password retrieved."
fi
echo ""


# Step 4: Display the summary
echo "--------------------------------------------------------"
echo "           ArgoCD is now exposed on your network        "
echo "--------------------------------------------------------"
print_info "URL:          https://${EXTERNAL_IP}"
print_info    "Username:     admin"
print_info "Password:     ${PASSWORD}"
echo "--------------------------------------------------------"
print_warning "Note 1: Your browser will show a security warning because the certificate is self-signed. It is safe to proceed."
print_warning "Note 2: It is highly recommended to log in and change the default password."
echo ""