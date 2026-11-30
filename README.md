# z-pi-local-install

Petit installateur pour configurer un environnement local autour de
[Pi coding agent][pi].

## Installation rapide

Cette commande télécharge le script depuis GitHub et l’exécute.
Pour l’inspecter au préalable, consultez la section suivante.

```bash
url="https://raw.githubusercontent.com/zuzu59/"\
"z-pi-local-install/master/install-pi-local.sh"
curl -fsSL "$url" | bash
```

Aucun `sudo` n’est nécessaire. Ne lancez pas le script avec des privilèges
administrateur.

## Prérequis

- `curl` pour l’installation rapide et l’installateur officiel de Pi
- `wget`, `tar`, `awk`, `sort` et les commandes Unix usuelles : `mkdir`,
  `mktemp` et `cp`
- Node.js et npm, installés par l’installateur officiel de Pi

## Ce que le script configure

- Installe Pi avec son installateur officiel si `~/.local/bin/pi` est absent.
- Ajoute temporairement au `PATH` le Node.js autonome installé par Pi, s’il
  se trouve sous `~/.local/share/pi-node` ou `$XDG_DATA_HOME/pi-node`.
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
url="https://raw.githubusercontent.com/zuzu59/"\
"z-pi-local-install/master/install-pi-local.sh"
curl -fsSL -o install-pi-local.sh "$url"
less install-pi-local.sh
bash install-pi-local.sh
```

Le script ajoute `~/.local/bin` au `PATH` pour sa propre exécution. Si
nécessaire, ajoutez ce dossier au `PATH` de votre shell pour pouvoir lancer
`pi` dans les nouveaux terminaux.

[pi]: https://pi.dev/
