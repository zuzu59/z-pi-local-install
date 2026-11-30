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

- Node.js et npm
- `curl` pour la commande d’installation rapide
- `wget`, `tar`, `awk`, `sort` et les commandes Unix usuelles : `mkdir`,
  `mktemp` et `cp`
- La commande `bili` dans le `PATH`, pour exécuter
  `bili plugin install pi`

## Ce que le script configure

- Installe Pi coding agent dans `~/.local` s’il n’y est pas déjà présent.
- Définit le mode TUI global par défaut sur `regular` dans
  `~/.pi/agent/settings.json`, en préservant les paramètres existants.
- Installe les extensions Billion Context, Hermes Memory et LiteLLM via la
  CLI Pi, puis lance `bili plugin install pi`.
- Télécharge l’archive des skills avec `wget` et extrait uniquement `apex`,
  les skills `better*`, `impeccable` et `dev-browser` dans
  `~/.agents/skills/`.
- Signale les dossiers de skills déjà présents et les conserve sans les
  remplacer.

Le script nécessite un accès réseau. npm et la CLI Pi téléchargent les
composants concernés ; `wget` télécharge l’archive des skills.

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
