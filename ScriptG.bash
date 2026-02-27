#!/bin/bash

# Fichier CSV
FICHIER="users.csv"

# Lecture du fichier
while IFS=";" read login password departement
do

echo "Traitement de $login..."

# Création groupe local si inexistant
if ! getent group $departement > /dev/null
then
    groupadd $departement
fi

# Création utilisateur local
if ! id $login > /dev/null 2>&1
then
    useradd -m -d /home/$login -s /bin/bash -g $departement $login
    echo "$login:$password" | chpasswd
fi

# Création groupe Samba si inexistant
samba-tool group add $departement 2>/dev/null

# Création utilisateur Samba AD
samba-tool user create $login $password \
--home-directory=/home/$login \
--home-drive=H: \
--profile-path=\\SRV-SAMBA\profiles\$login

# Ajout de l'utilisateur dans son groupe Samba
samba-tool group addmembers $departement $login

echo "$login créé avec succès."

done < $FICHIER

echo "Création terminée."

#-----------------------------
# Rendre le script exécutable
#-----------------------------
chmod +x creation_users.sh
sudo ./creation_users.sh

#-----------------------------
# Vérifications demandées
#-----------------------------
samba-tool user list
samba-tool group list
ls -l /home/

#-----------------------------
# Vérifier les comptes locaux
#-----------------------------
cat /etc/passwd

echo "done"