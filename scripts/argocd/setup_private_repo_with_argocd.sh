#!/bin/bash

# Script to securely connect a private GitHub repository to ArgoCD using an SSH Deploy Key.
# It guides the user through the process step-by-step.

# --- Functions for colored output ---
print_info() { echo -e "\033[34m[INFO]\033[0m $1"; }
print_success() { echo -e "\033[32m[SUCCESS]\033[0m $1"; }
print_warning() { echo -e "\033[33m[WARNING]\033[0m $1"; }
print_error() { echo -e "\033[31m[ERROR]\033[0m $1"; }
print_highlight() { echo -e "\033[36m$1\033[0m"; }

# --- Prerequisite Checks ---
print_info "Checking for required tools (git, ssh-keygen, kubectl)..."
if ! command -v git &> /dev/null || ! command -v ssh-keygen &> /dev/null || ! command -v kubectl &> /dev/null; then
    print_error "One or more required tools (git, ssh-keygen, kubectl) are not installed. Please install them."
    exit 1
fi
print_success "All required tools are present."
echo ""

# --- User Input ---
read -p "Enter your GitHub username: " GITHUB_USER
read -p "Enter your GitHub repository name (e.g., T-CLO-902-TLS_1): " REPO_NAME

if [ -z "$GITHUB_USER" ] || [ -z "$REPO_NAME" ]; then
    print_error "GitHub username and repository name cannot be empty."
    exit 1
fi

REPO_URL="git@github.com:${GITHUB_USER}/${REPO_NAME}.git"
KEY_DIR="ssh-key-argocd"
KEY_FILE="${KEY_DIR}/argocd_deploy_key_${REPO_NAME}"

echo ""
print_info "Will configure ArgoCD for repository: $REPO_URL"
echo ""

# --- Step 1: Generate SSH Key Pair in a dedicated directory ---
print_info "Generating a new ED25519 SSH key pair for ArgoCD..."

# Create the directory if it doesn't exist
mkdir -p "$KEY_DIR"

# Use ED25519 for better security and performance. -N "" for no passphrase.
ssh-keygen -t ed25519 -f "$KEY_FILE" -N "" -q -C "argocd-${REPO_NAME}"

if [ ! -f "${KEY_FILE}" ] || [ ! -f "${KEY_FILE}.pub" ]; then
    print_error "Failed to create SSH key files in '${KEY_DIR}'. Please check permissions."
    exit 1
fi
print_success "SSH key pair created in '${KEY_DIR}' directory."
echo ""

# --- Step 2: Guide user to add the Deploy Key to GitHub ---
PUBLIC_KEY=$(cat "${KEY_FILE}.pub")
GITHUB_DEPLOY_KEY_URL="https://github.com/${GITHUB_USER}/${REPO_NAME}/settings/keys/new"

echo "------------------------- MANUAL ACTION REQUIRED -------------------------"
print_info "You now need to add the public key as a 'Deploy Key' on GitHub."
echo ""
print_info "1. Open this URL in your browser:"
print_highlight "$GITHUB_DEPLOY_KEY_URL"
echo ""
print_info "2. Give it a Title, for example: 'ArgoCD Production Cluster'"
echo ""
print_info "3. Copy the entire block below and paste it into the 'Key' field:"
echo "--- BEGIN PUBLIC KEY ---"
print_highlight "$PUBLIC_KEY"
echo "---- END PUBLIC KEY ----"
echo ""
print_warning "4. IMPORTANT: Leave the 'Allow write access' box UNCHECKED."
echo "   ArgoCD only needs read-only access."
echo ""
print_info "5. Click 'Add key'."
echo "------------------------------------------------------------------------"
echo ""
read -p "Press [Enter] here once you have added the key to GitHub..."
echo ""

# --- Step 3: Add the private key as a Secret in Kubernetes for ArgoCD ---
print_info "Adding the private repository configuration to ArgoCD..."

# Convert repo name to a DNS-friendly slug for the secret name
# **FIX**: Added 'sed' to remove any trailing hyphen to pass RFC 1123 validation.
SECRET_NAME_SLUG=$(echo "$REPO_NAME" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9-' '-' | sed 's/-$//')

# Create the Kubernetes secret manifest using a 'here document' and apply it
kubectl apply -n argocd -f - <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: repo-${SECRET_NAME_SLUG}
  namespace: argocd
  labels:
    argocd.argoproj.io/secret-type: repository
stringData:
  type: git
  url: ${REPO_URL}
  sshPrivateKey: |
$(sed 's/^/    /' "${KEY_FILE}")
EOF

if [ $? -ne 0 ]; then
    print_error "Failed to create the repository secret in Kubernetes."
    print_warning "Please check kubectl logs or permissions."
    exit 1
fi

print_success "ArgoCD has been configured to access your private repository."
echo ""

# --- Step 4: Cleanup ---
print_info "The private key is now securely stored in a Kubernetes secret."
read -p "Do you want to delete the local key directory ('${KEY_DIR}')? [y/N] " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    rm -rf "$KEY_DIR"
    print_success "Local key directory has been deleted."
else
    print_warning "Please delete the local key directory ('${KEY_DIR}') manually for security."
fi

echo ""
echo "------------------------- CONFIGURATION COMPLETE -------------------------"
print_success "You can now create your ArgoCD Application manifest pointing to:"
print_highlight "${REPO_URL}"
echo "ArgoCD will use the new SSH key to connect."
echo "------------------------------------------------------------------------"