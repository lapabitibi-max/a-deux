# À deux

Le budget partagé d'un couple : qui paie quoi, combien garder sur chaque paie, les dettes, les objectifs, le calendrier et les tâches. Application installable sur le téléphone : icône sur l'écran d'accueil, plein écran, fonctionne sans Internet.

**Ouvrir l'app : https://lapabitibi-max.github.io/a-deux/**

Ce dépôt contient seulement l'app prête à l'emploi. Aucune donnée personnelle n'y est enregistrée : les chiffres restent sur le téléphone, ou dans votre propre projet Firebase si vous partagez à deux.

## 1. Mettre l'app en ligne (une seule fois)

Dans ce dépôt : **Settings** → **Pages** → **Source** : **Deploy from a branch** → **Branch** : `main`, dossier **/ (root)** → **Save**. L'adresse ci-dessus fonctionne 1 à 2 minutes plus tard.

## 2. L'installer sur le téléphone

Installer l'app **avant** d'entrer ses chiffres : sur iPhone, l'app installée garde ses données à part de Safari. Utiliser un onglet normal, pas la navigation privée.

**iPhone (Safari)**
1. Ouvrir https://lapabitibi-max.github.io/a-deux/ dans **Safari**.
2. Toucher **Partager** (le carré avec une flèche vers le haut).
3. Toucher **Sur l'écran d'accueil**, puis **Ajouter**.
4. Ouvrir À deux depuis l'icône.

**Android (Chrome)**
1. Ouvrir l'adresse dans **Chrome**.
2. Toucher **Installer**, ou le menu **⋮** → **Installer l'application**.

Au premier lancement :
- **Commencer sur ce téléphone** : tout fonctionne tout de suite ; les chiffres restent sur ce téléphone.
- **Partager à deux** : chacun son téléphone, les mêmes chiffres en direct (section 3).

On peut commencer seul et passer au partage plus tard (Accueil → **Nos données** → **Passer au partage à deux**) : les chiffres sont copiés dans le foyer partagé.

## 3. Partager à deux

Le partage passe par Firebase (Google), gratuit pour deux personnes. Le projet se crée une seule fois, avec un compte Google, de préférence sur un ordinateur.

1. Aller sur https://console.firebase.google.com → **Créer un projet** → nom `a-deux` → Google Analytics n'est pas nécessaire.
2. Dans le projet : **Ajouter une application** → icône **Web** (`</>`) → surnom `À deux` → **Enregistrer**. Copier tout le bloc `const firebaseConfig = { … }`.
3. **Authentication** → **Commencer** → **Méthode de connexion** → **Adresse e-mail/Mot de passe** → activer → **Enregistrer**.
4. **Authentication** → **Paramètres** → **Domaines autorisés** → **Ajouter un domaine** → `lapabitibi-max.github.io`.
5. **Firestore Database** → **Créer une base de données** → emplacement `northamerica-northeast1 (Montréal)` → mode **production** → **Créer**.
6. Onglet **Règles** de Firestore : remplacer tout le texte par le contenu de [`firestore.rules`](firestore.rules) → **Publier**.

Ensuite, dans l'app :

- **Personne 1** : **Partager à deux** (ou Accueil → **Nos données** → **Passer au partage à deux**) → coller le bloc `firebaseConfig` → **Créer mon compte** → **Créer notre foyer** → **Inviter mon ou ma partenaire** → envoyer le lien.
- **Personne 2** : installer l'app (section 2), l'ouvrir → **Partager à deux** → coller le **lien d'invitation** reçu → **Créer mon compte**. Elle arrive dans le même budget.

Le foyer se ferme dès qu'il a deux personnes : le lien ne laisse entrer personne d'autre. Chacun peut se connecter sur un autre appareil avec son compte et retrouve le même foyer.

## Sauvegarde

Accueil → **Nos données** → **Exporter une sauvegarde** crée un fichier `.json`. **Importer une sauvegarde** le remet dans l'app.
