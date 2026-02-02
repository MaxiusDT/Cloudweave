#!/bin/bash

#-------------------------------------------------------------------------------
# Configure Argo CD for Ingress TLS Termination
#
# This script adds the `server.insecure: "true"` parameter to the
# `argocd-cmd-params-cm` ConfigMap and restarts the argocd-server.
# It provides real-time visual feedback of the pod status during the update.
#-------------------------------------------------------------------------------

# Exit immediately if a command exits with a non-zero status.
set -e

# Define variables for clarity
ARGOCD_NAMESPACE="argocd"
CONFIGMAP_NAME="argocd-cmd-params-cm"
DEPLOYMENT_NAME="argocd-server"

# --- Functions for colored output ---
BOLD="\033[1m"
GREEN="\033[0;32m"
YELLOW="\033[0;33m"
RED="\033[0;31m"
NC="\033[0m" # No Color

cecho() {
    echo -e "${2}${1}${NC}"
}

# --- Main script ---

cecho "=================================================" $BOLD
cecho "  Configuration d'ArgoCD pour la Terminaison TLS  " $BOLD
cecho "=================================================" $BOLD

# ... (Les étapes 1 et 2 restent identiques) ...

cecho "\n▶️  Étape 1: Vérification de l'existence de la ConfigMap '${CONFIGMAP_NAME}'..." $YELLOW
if ! kubectl get configmap "$CONFIGMAP_NAME" -n "$ARGOCD_NAMESPACE" &> /dev/null; then
    cecho "❌ Erreur: La ConfigMap '${CONFIGMAP_NAME}' n'a pas été trouvée dans le namespace '${ARGOCD_NAMESPACE}'." $RED
    exit 1
fi
cecho "✅ La ConfigMap existe." $GREEN

cecho "\n▶️  Étape 2: Modification de la ConfigMap pour ajouter 'server.insecure: \"true\"'..." $YELLOW
kubectl patch configmap "$CONFIGMAP_NAME" \
  -n "$ARGOCD_NAMESPACE" \
  --type merge \
  -p '{"data":{"server.insecure":"true"}}'
cecho "✅ ConfigMap modifiée avec succès." $GREEN

# --- NOUVELLE PARTIE AMÉLIORÉE POUR LE SUIVI ---

cecho "\n▶️  Étape 3: Redémarrage du déploiement '${DEPLOYMENT_NAME}' pour appliquer les changements..." $YELLOW
kubectl rollout restart deployment "$DEPLOYMENT_NAME" -n "$ARGOCD_NAMESPACE"
echo # Add a newline for better formatting

cecho "⏳ Suivi en temps réel du statut des pods ArgoCD... (Appuyez sur Ctrl+C pour annuler)" $YELLOW
cecho "---------------------------------------------------------------------------------" $BOLD

# Start watching pods in the background
# We filter on the app name to keep the output clean
kubectl get pods -n "$ARGOCD_NAMESPACE" -l "app.kubernetes.io/name=${DEPLOYMENT_NAME}" -w &
# Store the Process ID (PID) of the background watch command
WATCH_PID=$!

# Ensure the background watch is killed when the script exits (normally, with error, or by Ctrl+C)
trap 'kill $WATCH_PID 2>/dev/null' EXIT

# Wait for the rollout to complete in the foreground.
# The `rollout status` command will exit with 0 on success, non-zero on failure/timeout.
if kubectl rollout status deployment "$DEPLOYMENT_NAME" -n "$ARGOCD_NAMESPACE" --timeout=300s; then
    cecho "---------------------------------------------------------------------------------" $BOLD
    cecho "\n🎉 Déploiement terminé avec succès !" $GREEN
    cecho "Le nouveau pod argocd-server est maintenant 'Running'." $BOLD
else
    cecho "---------------------------------------------------------------------------------" $BOLD
    cecho "\n❌ Le déploiement a échoué ou a dépassé le temps imparti (timeout)." $RED
    cecho "Veuillez vérifier les événements du nouveau pod avec 'kubectl describe pod <nom-du-nouveau-pod> -n ${ARGOCD_NAMESPACE}'." $YELLOW
    # The script will exit here due to `set -e` if rollout status fails
fi

# The 'trap' will automatically kill the background watch process upon exit.
# We can sleep for a second to ensure the final pod status is displayed.
sleep 1 