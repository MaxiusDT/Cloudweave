#!/bin/bash

set -e

C_RESET='\033[0m'; C_RED='\033[0;31m'; C_GREEN='\033[0;32m'; C_YELLOW='\033[0;33m'; C_CYAN='\033[0;36m'; C_WHITE='\033[1;37m'
print_step() { echo -e "\n${C_CYAN}--- $1 ---${C_RESET}"; }
check_command() { if ! command -v "$1" &> /dev/null; then echo -e "${C_RED}[ERREUR] '$1' introuvable.${C_RESET}"; return 1; fi; echo -e "${C_GREEN}[OK] '$1' trouvé.${C_RESET}"; return 0; }

# SAISIE UTILISATEUR

clear
echo -e "${C_CYAN}================================================================="
echo -e " Configuration du Chiffrement Interne (mTLS) avec Istio "
echo -e "=================================================================${C_RESET}"
echo
echo -e "${C_YELLOW}AVERTISSEMENT: Ce script va installer un Service Mesh (Istio)."
echo -e "Cela modifiera en profondeur le réseau de votre cluster.${C_RESET}"
echo

read -p "Entrez le nom du Namespace à sécuriser (ex: le namespace de votre app Angular): " TARGET_NAMESPACE

if [[ -z "$TARGET_NAMESPACE" ]]; then
    echo -e "${C_RED}[ERREUR] Le nom du namespace est requis.${C_RESET}"
    exit 1
fi

if ! kubectl get namespace "$TARGET_NAMESPACE" &> /dev/null; then
    echo -e "${C_RED}[ERREUR] Le namespace '$TARGET_NAMESPACE' n'existe pas. Veuillez le créer d'abord.${C_RESET}"
    exit 1
fi

# INSTALLATION D'ISTIO

print_step "Étape 1: Installation de l'outil 'istioctl'"
if ! check_command "istioctl"; then
    echo "--> 'istioctl' non trouvé. Téléchargement en cours..."
    # Télécharge la dernière version et l'ajoute au PATH pour la session actuelle
    ISTIO_VERSION=$(curl -sL https://api.github.com/repos/istio/istio/releases/latest | grep tag_name | cut -d '"' -f 4)
    curl -L https://istio.io/downloadIstio | ISTIO_VERSION=$ISTIO_VERSION sh -
    export PATH="$PATH:$(pwd)/istio-$ISTIO_VERSION/bin"
    echo -e "${C_GREEN}[OK] 'istioctl' a été installé et ajouté au PATH pour cette session.${C_RESET}"
fi

print_step "Étape 2: Installation du Control Plane d'Istio dans le cluster"
# le profil "demo" qui inclut des composants de base.
if ! kubectl get namespace "istio-system" &> /dev/null; then
    echo "--> Installation d'Istio avec le profil 'demo'..."
    istioctl install --set profile=demo -y
    echo -e "${C_GREEN}[OK] Istio a été installé dans le namespace 'istio-system'.${C_RESET}"
else
    echo -e "${C_GREEN}[OK] Le namespace 'istio-system' existe déjà. On suppose qu'Istio est installé.${C_RESET}"
fi

# CONFIGURATION DU CHIFFREMENT (mTLS)

print_step "Étape 3: Activation de l'injection automatique de sidecar"
echo "--> Ajout du label 'istio-injection=enabled' au namespace '$TARGET_NAMESPACE'..."
kubectl label namespace "$TARGET_NAMESPACE" istio-injection=enabled --overwrite=true
echo -e "${C_GREEN}[OK] Le namespace est maintenant prêt pour l'injection.${C_RESET}"

print_step "Étape 4: Application d'une politique de sécurité pour forcer mTLS"
echo "--> Création d'une ressource 'PeerAuthentication' en mode STRICT..."
# Ce fichier YAML dit à Istio: "Dans ce namespace, tout le trafic DOIT être chiffré (mTLS). Refuse tout ce qui ne l'est pas."
cat > strict-mtls.yaml <<EOF
apiVersion: "security.istio.io/v1beta1"
kind: "PeerAuthentication"
metadata:
  name: "default"
  namespace: "${TARGET_NAMESPACE}"
spec:
  mtls:
    mode: STRICT
EOF
kubectl apply -f strict-mtls.yaml
echo -e "${C_GREEN}[OK] La politique mTLS STRICT a été appliquée.${C_RESET}"

print_step "Étape 5: Redéploiement des applications pour injecter les sidecars"
echo -e "${C_YELLOW}C'EST L'ÉTAPE CRUCIALE. Nous allons redémarrer tous les déploiements dans '$TARGET_NAMESPACE' pour qu'Istio puisse injecter les proxys.${C_RESET}"
read -p "Appuyez sur [Entrée] pour continuer..."

kubectl rollout restart deployment -n "$TARGET_NAMESPACE"
echo "--> Redémarrage des déploiements initié. Surveillance en cours..."
kubectl rollout status deployment -n "$TARGET_NAMESPACE" --timeout=5m
echo -e "${C_GREEN}[OK] Tous les déploiements ont été redémarrés avec succès.${C_RESET}"

# VÉRIFICATION

print_step "Étape 6: Vérification de la configuration"
echo "--> 1. Vérification des pods: ils devraient avoir 2/2 conteneurs (app + istio-proxy)"
kubectl get pods -n "$TARGET_NAMESPACE"

echo -e "\n--> 2. Vérification du statut des proxys (doivent être 'SYNCED')"
istioctl proxy-status

echo -e "\n${C_YELLOW}--> 3. VÉRIFICATION FINALE: Analyse du statut mTLS entre les services${C_RESET}"
echo "Cette commande va vérifier si les communications entre vos services et le control plane sont bien chiffrées."
# On cherche les services dans le namespace de l'utilisateur et dans le control plane
istioctl authn tls-check $(kubectl get svc -n "$TARGET_NAMESPACE" -o jsonpath='{.items[*].metadata.name}') -n "$TARGET_NAMESPACE"
echo "---"
istioctl authn tls-check istiod.istio-system.svc.cluster.local

# INSTRUCTIONS FINALES
echo -e "\n${C_GREEN}====================== CONFIGURATION mTLS TERMINÉE ======================"
echo
echo -e "Le chiffrement interne (mTLS) est maintenant actif pour le namespace '${C_YELLOW}${TARGET_NAMESPACE}${C_RESET}'."
echo -e "Tout le trafic de pod à pod au sein de ce namespace est maintenant automatiquement chiffré."
echo
echo -e "${C_CYAN}Points importants :${C_RESET}"
echo -e "  - ${C_WHITE}Performance :${C_RESET} Surveillez la consommation de ressources de votre cluster."
echo -e "  - ${C_WHITE}Trafic Externe :${C_RESET} Le trafic arrivant de votre Nginx Ingress n'est pas chiffré par mTLS par défaut car Nginx est en dehors du 'mesh'. C'est normal. La communication Nginx -> App se fait en HTTP."
echo -e "  - ${C_WHITE}Débug :${C_RESET} Si une application ne peut plus communiquer, la cause est souvent une mauvaise configuration réseau qui empêche le proxy de fonctionner. Utilisez 'kubectl logs <pod> -c istio-proxy' pour débugger."
echo -e "${C_GREEN}=======================================================================${C_RESET}"

# Nettoyage des fichiers temporaires
rm -f strict-mtls.yaml
# rm -rf istio-* # Décommentez si vous voulez supprimer le dossier d'installation d'istioctl

exit 0