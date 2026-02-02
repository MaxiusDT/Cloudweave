#!/bin/bash

#-------------------------------------------------------------------------------
# Script pour générer un certificat TLS Wildcard auto-signé et créer les secrets
# Kubernetes correspondants dans plusieurs namespaces.
#
# Ce script va :
# 1. Créer un répertoire `keys` pour les fichiers de certificat.
# 2. Générer une clé privée et un certificat auto-signé.
# 3. Créer le secret TLS dans les namespaces spécifiés.
# 4. Proposer de nettoyer les fichiers générés à la fin.
#-------------------------------------------------------------------------------

# --- Configuration ---
DOMAIN="moncluster.local"
CERT_DIR="keys"
KEY_FILE="${CERT_DIR}/${DOMAIN}.key"
CERT_FILE="${CERT_DIR}/${DOMAIN}.crt"
SECRET_NAME="${DOMAIN}-wildcard-tls"
# Liste des namespaces où le secret doit être créé (séparés par des espaces)
NAMESPACES="argocd frontend grafana"

# --- Fonctions pour les couleurs ---
BOLD="\033[1m"
GREEN="\033[0;32m"
YELLOW="\033[0;33m"
RED="\033[0;31m"
NC="\033[0m" # No Color

cecho() {
    echo -e "${2}${1}${NC}"
}

# --- Main script ---
set -e # Arrêter le script en cas d'erreur

cecho "================================================================" $BOLD
cecho "  Génération du certificat et création des Secrets Kubernetes   " $BOLD
cecho "================================================================" $BOLD

# --- Étape 1: Création du répertoire de travail ---
cecho "\n▶️  Étape 1: Création du répertoire de travail..." $YELLOW
if [ -d "$CERT_DIR" ]; then
    cecho "Le répertoire '${CERT_DIR}' existe déjà. Le contenu sera écrasé." $YELLOW
else
    mkdir -p "$CERT_DIR"
    cecho "Répertoire '${CERT_DIR}' créé." $GREEN
fi

# --- Étape 2: Génération du certificat TLS Wildcard ---
cecho "\n▶️  Étape 2: Génération du certificat auto-signé pour '*.${DOMAIN}'..." $YELLOW
openssl req -x509 -nodes -days 3650 -newkey rsa:2048 \
  -keyout "$KEY_FILE" \
  -out "$CERT_FILE" \
  -subj "/CN=*.${DOMAIN}" \
  &> /dev/null # Masquer la sortie verbeuse d'openssl

if [ -f "$KEY_FILE" ] && [ -f "$CERT_FILE" ]; then
    cecho "✅ Fichiers de certificat générés avec succès dans le dossier '${CERT_DIR}/'." $GREEN
else
    cecho "❌ Erreur lors de la génération des fichiers de certificat." $RED
    exit 1
fi

# --- Étape 3: Création des secrets TLS dans les namespaces ---
cecho "\n▶️  Étape 3: Création/Mise à jour du secret '${SECRET_NAME}' dans les namespaces..." $YELLOW

for NS in $NAMESPACES; do
    cecho "  -> Traitement du namespace '${NS}'..." $BOLD

    # Vérifier si le namespace existe
    if ! kubectl get namespace "$NS" &> /dev/null; then
        cecho "    ❌ Avertissement: Le namespace '${NS}' n'existe pas. Le secret ne sera pas créé." $RED
        continue # Passer au namespace suivant
    fi

    # Supprimer l'ancien secret s'il existe, pour permettre une mise à jour propre
    kubectl delete secret tls "$SECRET_NAME" --namespace "$NS" --ignore-not-found=true

    # Créer le nouveau secret
    kubectl create secret tls "$SECRET_NAME" \
        --namespace "$NS" \
        --key "$KEY_FILE" \
        --cert "$CERT_FILE"
    
    cecho "    ✅ Secret '${SECRET_NAME}' créé avec succès dans le namespace '${NS}'." $GREEN
done

# --- Étape 4: Nettoyage (optionnel) ---
cecho "\n▶️  Étape 4: Nettoyage des fichiers locaux..." $YELLOW
cecho "Les fichiers de clé privée et de certificat ont été créés dans le dossier '${CERT_DIR}/'." $BOLD
# Le -n 1 lit un seul caractère, -r empêche l'interprétation des backslashs
read -p "Voulez-vous supprimer ce dossier et son contenu maintenant ? (o/N) " -n 1 -r REPLY
echo # Aller à la ligne après la réponse de l'utilisateur

if [[ $REPLY =~ ^[Oo]$ ]]; then
    cecho "\n🗑️  Suppression du dossier '${CERT_DIR}'..." $YELLOW
    rm -rf "$CERT_DIR"
    cecho "✅ Dossier supprimé." $GREEN
else
    cecho "\nℹ️  Le dossier '${CERT_DIR}' n'a pas été supprimé." $YELLOW
fi

cecho "\n🎉 Opération terminée avec succès !" $GREEN