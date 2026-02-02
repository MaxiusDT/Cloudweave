#!/bin/bash

# Chemin vers le dossier contenant les manifestes d'applications ArgoCD
APPS_DIR="/home/bastien/epitech/M2/T-CLO-902/repo/infra-app-of-apps/argocd-apps"

# Couleurs pour une meilleure lisibilité
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# --- Vérification du répertoire ---
if [ ! -d "$APPS_DIR" ]; then
    echo -e "${YELLOW}Erreur : Le répertoire '${APPS_DIR}' n'existe pas.${NC}"
    exit 1
fi

# --- Demande du nom de la branche ---
read -p "Entrez le nouveau nom de la branche pour targetRevision : " NEW_BRANCH_NAME

# Vérifie si l'utilisateur a entré quelque chose
if [ -z "$NEW_BRANCH_NAME" ]; then
    echo -e "${YELLOW}Aucun nom de branche fourni. Annulation.${NC}"
    exit 1
fi

echo ""

# --- Traitement des fichiers ---
find "$APPS_DIR" -type f -name "*.yaml" | while read -r file; do
    echo -n "Traitement du fichier : $(basename "$file")... "
    sed -i "s|^\\(\\s*targetRevision:\\s*\\).*$|\\1$NEW_BRANCH_NAME|" "$file"
    echo -e "${GREEN}OK${NC}"
done

echo ""
echo -e "${GREEN}Mise à jour de 'targetRevision' terminée pour tous les fichiers dans ${APPS_DIR}.${NC}"
echo -e "N'oubliez pas de vérifier les changements avec ${YELLOW}git status${NC} et de les commiter."