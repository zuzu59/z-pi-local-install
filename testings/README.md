# Tests d’installation dans Docker

Ce test exécute l’installateur Pi dans un conteneur Ubuntu jetable. Il permet
notamment de vérifier l’installation des extensions, du CLI `bili` et des
skills sans modifier le système ni le dossier personnel de l’hôte.

Le conteneur utilise Ubuntu 24.04 et Node.js 22 avec npm. Il a été testé le
2026-11-30 sur amd64 avec Ubuntu 24.04.5, Node.js v22.23.5 et npm 10.9.9.
Zsh et Fish sont aussi installés pour vérifier les fichiers de démarrage de ces
shells sur Linux.
Node.js est fourni pour que l’installateur officiel de Pi puisse s’exécuter
sans prompt interactif pendant le test. Les images de base sont épinglées par
digest ; les paquets Ubuntu sont récupérés depuis les dépôts au moment du
build.

## Prérequis

- Docker avec accès réseau à Docker Hub, npm, pi.dev et GitHub
- Être à la racine du dépôt pour les commandes ci-dessous

## Construire l’image de test

```bash
docker build --pull -f testings/Dockerfile \
  -t pi-installer-test:local testings
```

## Tester le script du checkout courant

Le script est monté en lecture seule. `HOME` et `XDG_DATA_HOME` sont isolés
dans le système de fichiers éphémère du conteneur.

```bash
docker run --rm --name pi-installer-test \
  -e HOME=/tmp/pi-installer-test-home \
  -e SHELL=/bin/bash \
  -e XDG_DATA_HOME=/tmp/pi-installer-test-home/.local/share \
  -v "$PWD/install-pi-local.sh:/tmp/install-pi-local.sh:ro" \
  pi-installer-test:local \
  bash -c 'bash /tmp/install-pi-local.sh'
```

## Tester la version publiée sur GitHub

Le test distant télécharge le script depuis GitHub. L’URL raw ne renvoie que
le contenu commité et poussé sur la branche demandée ; les changements locaux
non poussés ne sont pas accessibles.

La commande teste `master` par défaut. Pour une branche temporaire, définir
`INSTALLER_BRANCH` avant de la lancer :

```bash
branch="${INSTALLER_BRANCH:-master}"
docker run --rm --name pi-installer-remote-test \
  -e HOME=/tmp/pi-installer-remote-test-home \
  -e SHELL=/bin/bash \
  -e XDG_DATA_HOME=/tmp/pi-installer-remote-test-home/.local/share \
  -e INSTALLER_BRANCH="$branch" \
  pi-installer-test:local \
  bash -c 'url="https://raw.githubusercontent.com/zuzu59/"\
"z-pi-local-install/${INSTALLER_BRANCH:-master}/install-pi-local.sh"
curl -fsSL "$url" | bash'
```

### Cycle recommandé pour tester un changement non publié

Ne pousse pas un commit de test sur `master` pour ensuite réécrire son
historique. Crée plutôt une branche temporaire ; son URL raw sert au test :

```bash
git status --short
git switch -c test-pi-installer
git add install-pi-local.sh
git commit -m "test: vérifier l’installation Pi"
git push -u origin test-pi-installer
INSTALLER_BRANCH=test-pi-installer
```

Lance ensuite la commande Docker ci-dessus dans le même terminal. Après le
test, si la branche ne doit pas être conservée :

```bash
git switch master
git push origin --delete test-pi-installer
git branch -D test-pi-installer
```

Cela supprime la branche de test locale et distante sans réécrire `master`.
Pour tester précisément l’URL `.../master/...`, le changement doit être
commité et poussé sur `master` ; conserve alors le commit s’il correspond à
une modification voulue.

## Résultat attendu

Le journal doit montrer l’installation du CLI Billion Context, puis
`bili plugin install pi`, et finir par `Installation terminée.`. Le message
`pi: already installed (...)` indique aussi un succès : le plugin est déjà
configuré dans le conteneur.

Les tests téléchargent et installent réellement Pi, les extensions npm et les
skills. Ils peuvent prendre plusieurs minutes et nécessitent une connexion
réseau. Le test ne couvre pas l’installation interactive de Node.js par Pi :
le conteneur fournit déjà Node.js et npm.

Le test standard configure Bash. Pour simuler un autre shell, passez
`-e SHELL=/bin/zsh` ou `-e SHELL=/usr/bin/fish` au `docker run` ; pour Zsh,
`ZDOTDIR` peut aussi être fourni. Vérifiez ensuite que le nouveau shell inclut
`$HOME/.local/bin` dans son `PATH`. Ce test Linux ne remplace pas un test dans
Terminal.app sur macOS ; macOS utilise Zsh par défaut depuis Catalina.

Références officielles pour les fichiers de démarrage :

- [Bash — Startup Files](https://www.gnu.org/software/bash/manual/html_node/Bash-Startup-Files.html)
- [Zsh — Startup/Shutdown Files](https://zsh.sourceforge.io/Doc/Release/Files.html)
- [Fish — Configuration files](https://fishshell.com/docs/current/language.html#configuration-files)
- [Fish — `fish_add_path`](https://fishshell.com/docs/current/cmds/fish_add_path.html)
- [Apple — Use zsh as the default shell on Mac](https://support.apple.com/en-us/102360)

## Nettoyage

Les conteneurs sont lancés avec `--rm` et sont supprimés à leur sortie.
Pour supprimer l’image de test après usage :

```bash
docker image rm pi-installer-test:local
```

Les images de base et le cache de build Docker ne sont pas supprimés.
