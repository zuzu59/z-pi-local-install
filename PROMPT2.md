# Générer un installateur local pour Pi

Écris un petit script Bash, prêt à être enregistré et exécuté par l’utilisateur sur sa propre machine, qui installe Pi coding agent et configure les éléments listés ci-dessous.

## Éléments à installer

1. **Pi coding agent** : https://pi.dev/
   - Configurer le mode TUI global par défaut sur `regular` dans `~/.pi/agent/settings.json`, en préservant les autres paramètres déjà présents.
2. **Extensions Pi** :
   - Billion Context : https://pi.dev/packages/billion-context — installer aussi son CLI `bili` dans l’espace utilisateur, puis exécuter `bili plugin install pi`.
   - Hermes Memory : https://pi.dev/packages/pi-hermes-memory?name=hermes
   - Provider LiteLLM : https://pi.dev/packages/pi-provider-litellm?name=litellm
3. **Skills**, dans `~/.agents/skills/`, et uniquement celles-ci :
   - `apex` : https://github.com/zuzu59/z-skills/tree/master/skills/apex
   - tous les répertoires correspondant à `better*` : https://github.com/zuzu59/z-skills/tree/master/skills/better*
   - `impeccable` : https://github.com/zuzu59/z-skills/tree/master/skills/impeccable
   - `dev-browser` : https://github.com/zuzu59/z-skills/tree/master/skills/dev-browser

## Contraintes du script

- Installe Pi en premier avec la commande officielle `curl -fsSL https://pi.dev/install.sh | sh`, qui fournit aussi Node.js et npm nécessaires aux étapes suivantes.
- Pour récupérer les skills depuis GitHub, utilise `wget` et aucun autre client de téléchargement. Les URL `/tree/...` désignent des dossiers, pas des fichiers téléchargeables directement : prévois une méthode fiable pour extraire uniquement les répertoires demandés.
- Installe dans l’espace utilisateur, sans privilèges administrateur. En plus de la configuration Pi et de `~/.agents/skills/`, ne modifie que les fichiers de démarrage shell nécessaires pour rendre `~/.local/bin` persistant dans le `PATH`.
- Rends le script relançable sans créer de doublons ni écraser silencieusement des fichiers existants. Signale clairement les conflits et les erreurs.
- Configure le `PATH` de façon idempotente selon le shell de connexion reconnu : Bash (`.bashrc` et le premier fichier existant parmi `.bash_profile`, `.bash_login`, `.profile`), Zsh (`$ZDOTDIR/.zshenv`), Fish (`${XDG_CONFIG_HOME:-$HOME/.config}/fish/config.fish`) et shells POSIX (`~/.profile`). Respecte `ZDOTDIR` et `XDG_CONFIG_HOME`, préserve tout contenu existant et utilise un bloc gardé contre les doublons.
- Ne devine pas les fichiers de démarrage des shells inconnus ou C-shell ; affiche une instruction manuelle. Demande un `logout/login` ou la réouverture du terminal uniquement quand une nouvelle configuration persistante a été ajoutée.
- Vérifie les prérequis nécessaires, affiche les étapes effectuées et arrête-toi proprement en cas d’échec.
- N’inclus pas de secrets ni d’identifiants.

## Réponse attendue

Fournis le contenu complet du script, avec une brève explication de son fonctionnement et des prérequis. **Ne lance pas le script, ne l’installe pas et ne modifie pas la machine courante.**