# z-pi-local-install

Petit installateur pour configurer un environnement local autour de
[Pi coding agent][pi].

## Installation rapide

Cette commande télécharge le script depuis GitHub et l’exécute.
Pour l’inspecter au préalable, consultez la section suivante.

```bash
curl -fsSL https://raw.githubusercontent.com/zuzu59/z-pi-local-install/master/install-pi-local.sh | bash
```

Aucun `sudo` n’est nécessaire. Ne lancez pas le script avec des privilèges
administrateur.

## Prérequis

- `curl` pour l’installation rapide et l’installateur officiel de Pi
- `wget`, `tar`, `awk`, `sort`, `grep`, `cat` et les commandes Unix
  usuelles : `mkdir`, `mktemp` et `cp`
- Node.js et npm, installés par l’installateur officiel de Pi

## Ce que le script configure

- Installe Pi avec son installateur officiel si `~/.local/bin/pi` est absent.
- Ajoute au `PATH` le Node.js autonome installé par Pi, s’il se trouve sous
  `~/.local/share/pi-node` ou `$XDG_DATA_HOME/pi-node`.
- Configure de façon persistante et idempotente `~/.local/bin` dans les fichiers
  de démarrage des shells Bash, Zsh, Fish et POSIX reconnus. Ne modifie pas les
  fichiers plusieurs fois ; affiche une instruction manuelle si le shell est
  inconnu.
- Définit le mode TUI global par défaut sur `regular` dans
  `~/.pi/agent/settings.json`, en préservant les paramètres existants.
- Installe les extensions Billion Context, Hermes Memory et LiteLLM via la
  CLI Pi. Installe aussi le CLI Billion Context dans `~/.local` pour rendre
  disponible la commande `bili`, puis exécute `bili plugin install pi`.
- Télécharge l’archive des skills avec `wget` et extrait uniquement `apex`,
  les skills `better*`, `impeccable` et `dev-browser` dans
  `~/.agents/skills/`.
- Signale les dossiers de skills déjà présents et les conserve sans les
  remplacer.

Le script installe Pi en premier avec sa commande officielle, qui fournit aussi
Node.js et npm pour installer les extensions :

```bash
curl -fsSL https://pi.dev/install.sh | sh
```

Le script nécessite un accès réseau. `curl` installe Pi, npm et la CLI Pi
récupèrent les extensions, et `wget` télécharge l’archive des skills.

## Inspecter puis exécuter manuellement

```bash
curl -fsSL -o install-pi-local.sh https://raw.githubusercontent.com/zuzu59/z-pi-local-install/master/install-pi-local.sh
less install-pi-local.sh
bash install-pi-local.sh
```

Le script configure `~/.local/bin` dans les fichiers de démarrage du shell
reconnu (`.bashrc` et le profil de connexion Bash actif, `.zshenv` dans
`$ZDOTDIR` pour Zsh, `config.fish` sous `$XDG_CONFIG_HOME` pour Fish, ou
`.profile` pour les shells POSIX). Il ajoute un bloc gardé contre les doublons
et ne le réécrit pas aux exécutions suivantes. C-shell et les shells inconnus
ne sont pas modifiés automatiquement ; le script indique alors la marche à
suivre.

Quand il vient d’ajouter la configuration, le script demande de se déconnecter
puis de se reconnecter (`logout/login`), ou de fermer et rouvrir le terminal,
pour que les nouvelles sessions trouvent `pi`. Si le chemin est déjà configuré,
il ne redemande pas de reconnexion.

[pi]: https://pi.dev/
