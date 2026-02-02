#!/bin/bash

set -e

C_RESET='\033[0m'; C_RED='\033[0;31m'; C_GREEN='\033[0;32m'; C_YELLOW='\033[0;33m'; C_CYAN='\033[0;36m'; C_WHITE='\033[1;37m'
print_step() { echo -e "\n${C_CYAN}--- $1 ---${C_RESET}"; }
check_command() { if ! command -v "$1" &> /dev/null; then echo -e "${C_RED}[ERREUR] '$1' introuvable.${C_RESET}"; exit 1; fi; echo -e "${C_GREEN}[OK] '$1' trouvé.${C_RESET}"; }
wait_for_pods() { echo -e "${C_YELLOW}--> Attente des pods ($2)...${C_RESET}"; kubectl wait --for=condition=ready pod -l "$2" -n "$1" --timeout=300s; echo -e "${C_GREEN}    Pods prêts !${C_RESET}"; }

# SAISIE UTILISATEUR

clear
echo -e "${C_CYAN}================================================================="
echo -e " Configuration HTTPS avec DNS Dynamique (No-IP) & Let's Encrypt "
echo -e "=================================================================${C_RESET}"
echo
echo -e "${C_YELLOW}ACTION REQUISE: Assurez-vous d'avoir créé votre compte et hostname sur https://www.noip.com/ AVANT.${C_RESET}"
echo

# --- Paramètres
NGINX_NAMESPACE="ingress-nginx"
CERT_MANAGER_NAMESPACE="cert-manager"
WORKING_DIR="https_noip_project"

# --- Saisie des informations
read -p "Entrez votre hostname No-IP (ex: mon-projet.ddns.net): " NOIP_HOSTNAME
read -p "Entrez votre nom d'utilisateur No-IP (généralement votre e-mail): " NOIP_USERNAME
read -s -p "Entrez votre mot de passe No-IP: " NOIP_PASSWORD
echo
read -p "Entrez votre adresse e-mail (pour Let's Encrypt): " USER_EMAIL
read -p "Entrez le Namespace de votre application Angular: " APP_NAMESPACE
read -p "Entrez le nom du Service Kubernetes de votre app Angular: " APP_SERVICE_NAME
read -p "Entrez le port de votre Service Kubernetes (ex: 80): " APP_SERVICE_PORT

if [[ -z "$NOIP_HOSTNAME" || -z "$NOIP_USERNAME" || -z "$NOIP_PASSWORD" || -z "$USER_EMAIL" || -z "$APP_NAMESPACE" || -z "$APP_SERVICE_NAME" || -z "$APP_SERVICE_PORT" ]]; then
    echo -e "${C_RED}[ERREUR] Toutes les informations sont requises. Arrêt du script.${C_RESET}"
    exit 1
fi

# EXÉCUTION

print_step "Étape 1: Vérification des prérequis"
check_command "kubectl"
check_command "helm"

print_step "Étape 2: Préparation du répertoire de travail"
rm -rf "$WORKING_DIR"
mkdir -p "$WORKING_DIR"
cd "$WORKING_DIR"

print_step "Étape 3: Installation/Vérification de Nginx Ingress"
if ! helm status nginx-ingress -n "$NGINX_NAMESPACE" &> /dev/null; then
    helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx; helm repo update
    helm install nginx-ingress ingress-nginx/ingress-nginx --namespace "$NGINX_NAMESPACE" --create-namespace --set controller.service.type=LoadBalancer
    wait_for_pods "$NGINX_NAMESPACE" "app.kubernetes.io/component=controller"
else
    echo -e "${C_GREEN}[OK] Nginx Ingress Controller est déjà installé.${C_RESET}"
fi

print_step "Étape 4: Installation/Vérification de Cert-Manager"
if ! helm status cert-manager -n "$CERT_MANAGER_NAMESPACE" &> /dev/null; then
    helm repo add jetstack https://charts.jetstack.io; helm repo update
    helm install cert-manager jetstack/cert-manager --namespace "$CERT_MANAGER_NAMESPACE" --create-namespace --version v1.12.0 --set installCRDs=true
    wait_for_pods "$CERT_MANAGER_NAMESPACE" "app.kubernetes.io/instance=cert-manager"
else
    echo -e "${C_GREEN}[OK] Cert-Manager est déjà installé.${C_RESET}"
fi

print_step "Étape 5: Configuration des émetteurs Let's Encrypt"
cat > letsencrypt-issuers.yaml <<EOF
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: $USER_EMAIL
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
    - http01:
        ingress:
          ingressClassName: nginx
EOF
kubectl apply -f letsencrypt-issuers.yaml
echo -e "${C_GREEN}[OK] ClusterIssuer 'letsencrypt-prod' créé/mis à jour.${C_RESET}"

print_step "Étape 6: Déploiement du client No-IP"
echo "--> Création du déploiement pour le client No-IP..."
# Note: Nous mettons les identifiants directement dans le YAML pour ce script simple.
# En production, il serait préférable d'utiliser un secret.
cat > noip-updater.yaml <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: noip-updater
  namespace: default
spec:
  replicas: 1
  selector:
    matchLabels:
      app: noip-updater
  template:
    metadata:
      labels:
        app: noip-updater
    spec:
      containers:
      - name: noip
        image: coppit/no-ip:latest
        env:
        - name: NOIP_USERNAME
          value: "$NOIP_USERNAME"
        - name: NOIP_PASSWORD
          value: "$NOIP_PASSWORD"
        - name: NOIP_HOSTNAMES
          value: "$NOIP_HOSTNAME"
        - name: NOIP_INTERVAL
          value: "5" # Check every 5 minutes
EOF
kubectl apply -f noip-updater.yaml
echo -e "${C_GREEN}[OK] Client No-IP déployé.${C_RESET}"
echo -e "${C_YELLOW}Veuillez patienter 1 à 2 minutes pour la mise à jour DNS initiale.${C_RESET}"
sleep 5

print_step "Étape 7: Génération du fichier Ingress final"
cd ..
cat > my-app-ingress.yaml <<EOF
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: ${APP_SERVICE_NAME}-ingress
  namespace: ${APP_NAMESPACE}
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"
    nginx.ingress.kubernetes.io/force-ssl-redirect: "true"
spec:
  ingressClassName: nginx
  tls:
  - hosts:
    - ${NOIP_HOSTNAME}
    secretName: ${APP_SERVICE_NAME}-tls
  rules:
  - host: ${NOIP_HOSTNAME}
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: ${APP_SERVICE_NAME}
            port:
              number: ${APP_SERVICE_PORT}
EOF

# INSTRUCTIONS FINALES


EXTERNAL_IP=$(kubectl get service nginx-ingress-ingress-nginx-controller -n "$NGINX_NAMESPACE" --template="{{range .status.loadBalancer.ingress}}{{.ip}}{{.hostname}}{{end}}")

echo -e "\n${C_GREEN}========================= CONFIGURATION TERMINÉE ========================="
echo
echo -e "Le script a terminé avec succès."
echo -e "L'adresse IP de votre Ingress est: ${C_YELLOW}${EXTERNAL_IP}${C_RESET}"
echo -e "Votre nom de domaine est: ${C_YELLOW}${NOIP_HOSTNAME}${C_RESET}"
echo
echo -e "${C_CYAN}PROCHAINE ÉTAPE :${C_RESET}"
echo -e "Un fichier nommé '${C_WHITE}my-app-ingress.yaml${C_RESET}' a été créé."
echo -e "Attendez quelques minutes que votre DNS soit bien propagé, puis appliquez-le :"
echo -e "${C_WHITE}   kubectl apply -f my-app-ingress.yaml${C_RESET}"
echo
echo -e "Après l'application, suivez la création du certificat avec :"
echo -e "${C_WHITE}   kubectl describe certificate ${APP_SERVICE_NAME}-tls -n ${APP_NAMESPACE}${C_RESET}"
echo
echo -e "Pour vérifier que le client No-IP fonctionne, regardez ses logs :"
echo -e "${C_WHITE}   kubectl logs -l app=noip-updater -n default -f${C_RESET}"
echo -e "${C_RED}RAPPEL: N'oubliez pas de confirmer votre hostname No-IP tous les 30 jours par e-mail !${C_RESET}"
echo -e "${C_GREEN}=======================================================================${C_RESET}"

exit 0