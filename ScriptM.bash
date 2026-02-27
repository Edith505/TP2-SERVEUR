#!/bin/bash

# Chemin vers le fichier CSV
CSV_FILE="utilisateurs.csv"

# Vérifier si le fichier CSV existe
if [ ! -f "$CSV_FILE" ]; then
    echo "Erreur : Le fichier $CSV_FILE n'existe pas."
    exit 1
fi

# Lire le fichier CSV ligne par ligne
while IFS=';' read -r login mot_de_passe departement; do
    # Ignorer la première ligne (en-tête)
    if [[ "$login" == "login" ]]; then
        continue
    fi

    # Vérifier si le groupe existe, sinon le créer
    if ! getent group "$departement" >/dev/null; then
        sudo groupadd "$departement"
        echo "Groupe $departement créé."
    fi

    # Vérifier si l'utilisateur existe, sinon le créer
    if ! id "$login" &>/dev/null; then
        # Créer l'utilisateur local
        sudo useradd -m -g "$departement" -s /bin/bash "$login"
        echo "Utilisateur local $login créé."

        # Définir le mot de passe de l'utilisateur local
        echo "$login:$mot_de_passe" | sudo chpasswd
        echo "Mot de passe défini pour $login."

        # Créer l'utilisateur Samba
        echo "$mot_de_passe" | sudo smbpasswd -a "$login" -s
        echo "Utilisateur Samba $login créé."
    else
        echo "L'utilisateur $login existe déjà."
    fi
done < "$CSV_FILE"

echo "Traitement terminé."

echo "done"