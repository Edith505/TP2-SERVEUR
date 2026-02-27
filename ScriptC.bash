#!/bin/bash
# Script de création des utilisateurs Samba AD-DC
# Québec Consulting International
# Usage : sudo bash create_users.sh

FICHIER_CSV="utilisateurs.csv"
DOMAINE="qci.local"   # Adapter selon votre domaine

# -----------------------------------------------
# Étape 1 : Créer les groupes locaux et Samba
# -----------------------------------------------
GROUPES=("Ventes_Marketing" "Finance" "Technologies_Information" "Direction")

for groupe in "${GROUPES[@]}"; do
    # Groupe local
    if ! getent group "$groupe" > /dev/null 2>&1; then
        groupadd "$groupe"
        echo "[OK] Groupe local créé : $groupe"
    else
        echo "[INFO] Groupe local déjà existant : $groupe"
    fi

    # Groupe Samba
    if ! samba-tool group list | grep -qi "^${groupe}$"; then
        samba-tool group add "$groupe"
        echo "[OK] Groupe Samba créé : $groupe"
    else
        echo "[INFO] Groupe Samba déjà existant : $groupe"
    fi
done

echo ""
echo "=== Création des utilisateurs ==="
echo ""

# -----------------------------------------------
# Étape 2 : Lire le CSV et créer les utilisateurs
# -----------------------------------------------
while IFS=';' read -r login motdepasse departement
do
    # Ignorer les lignes vides ou commentaires
    [[ -z "$login" || "$login" == \#* ]] && continue

    echo "--- Traitement : $login ($departement) ---"

    # Créer l'utilisateur local avec répertoire home
    if ! id "$login" > /dev/null 2>&1; then
        useradd -m -d "/home/$login" -g "$departement" -s /bin/bash "$login"
        echo "$login:$motdepasse" | chpasswd
        echo "[OK] Utilisateur local créé : $login  (home: /home/$login)"
    else
        echo "[INFO] Utilisateur local déjà existant : $login"
    fi

    # Créer l'utilisateur dans Samba AD
    if ! samba-tool user list | grep -qi "^${login}$"; then
        samba-tool user create "$login" "$motdepasse" \
            --department="$departement" \
            --login-shell=/bin/bash \
            --home-directory="/home/$login"
        echo "[OK] Utilisateur Samba créé : $login"
    else
        echo "[INFO] Utilisateur Samba déjà existant : $login"
    fi

    # Ajouter l'utilisateur au groupe Samba
    samba-tool group addmembers "$departement" "$login"
    echo "[OK] $login ajouté au groupe Samba : $departement"

    # Ajouter l'utilisateur au groupe local (au cas où useradd n'aurait pas suffi)
    usermod -aG "$departement" "$login"
    echo "[OK] $login ajouté au groupe local : $departement"

    echo ""

done < "$FICHIER_CSV"

echo "=== Terminé ==="
echo ""
echo "Vérifications rapides :"
echo "  samba-tool user list"
echo "  samba-tool group list"
echo "  ls -l /home/"
echo "  cat /etc/passwd"

echo "done"