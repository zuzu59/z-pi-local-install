#!/usr/bin/env bash
set -Eeuo pipefail

# Installe Pi dans ~/.local et les skills demandées dans ~/.agents/skills.
# Les extensions sont ajoutées à la configuration Pi via la CLI `pi`.

readonly SKILLS_ARCHIVE_URL='https://codeload.github.com/zuzu59/z-skills/tar.gz/refs/heads/master'
readonly LOCAL_PREFIX="${HOME}/.local"
readonly SKILLS_DIR="${HOME}/.agents/skills"
readonly INITIAL_PATH="${PATH:-}"

log() { printf '\n==> %s\n' "$*"; }
die() { printf 'Erreur : %s\n' "$*" >&2; exit 1; }

for dependency in curl wget tar awk sort mkdir mktemp cp grep cat; do
  command -v "$dependency" >/dev/null 2>&1 || die "La commande ${dependency} est requise."
done

mkdir -p "$LOCAL_PREFIX/bin" "$SKILLS_DIR"
case ":${PATH}:" in
  *":${LOCAL_PREFIX}/bin:"*) ;;
  *) export PATH="${LOCAL_PREFIX}/bin:${PATH}" ;;
esac

add_pi_node_to_path() {
  local pi_node_bin="${XDG_DATA_HOME:-${HOME}/.local/share}/pi-node/current/bin"
  if [[ -x "${pi_node_bin}/node" ]]; then
    case ":${PATH}:" in
      *":${pi_node_bin}:"*) ;;
      *) export PATH="${pi_node_bin}:${PATH}" ;;
    esac
  fi
}

PATH_CONFIG_CHANGED=0
PATH_CONFIG_PRESENT=0
PATH_CONFIG_FAILED=0
PATH_CONFIG_SUPPORTED=1
PATH_CONFIG_START='# >>> z-pi-local-install PATH >>>'
PATH_CONFIG_END='# <<< z-pi-local-install PATH <<<'

path_config_exists() {
  local config_file="$1"
  local shell_type="$2"
  [[ -f "$config_file" ]] || return 1
  if grep -Fqx "$PATH_CONFIG_START" "$config_file" \
    && grep -Fqx "$PATH_CONFIG_END" "$config_file"; then
    return 0
  fi
  case "$shell_type" in
    fish)
      awk '
        /^[[:space:]]*#/ { next }
        {
          line = $0
          sub(/[[:space:]]+#.*/, "", line)
          if (
            (line ~ /^[[:space:]]*fish_add_path([[:space:]]|$)/ ||
              line ~ /^[[:space:]]*set[[:space:]].*[[:space:]]PATH([[:space:]]|$)/) &&
            index(line, ".local/bin")
          ) found = 1
        }
        END { exit !found }
      ' "$config_file"
      ;;
    posix)
      awk '
        /^[[:space:]]*#/ { next }
        {
          line = $0
          sub(/[[:space:]]+#.*/, "", line)
          if (line ~ /^[[:space:]]*(export[[:space:]]+)?PATH[[:space:]]*=/ && index(line, ".local/bin")) found = 1
        }
        END { exit !found }
      ' "$config_file"
      ;;
  esac
}

ensure_posix_path_config() {
  local config_file="$1"
  mkdir -p "${config_file%/*}" || {
    PATH_CONFIG_FAILED=1
    printf 'Avertissement : impossible de créer %s.\n' "${config_file%/*}" >&2
    return 0
  }
  if path_config_exists "$config_file" posix; then
    PATH_CONFIG_PRESENT=1
    return 0
  fi
  if ! {
    [[ ! -s "$config_file" ]] || printf '\n'
    cat <<'PATH_CONFIG'
# >>> z-pi-local-install PATH >>>
case ":${PATH:-}:" in
  *":$HOME/.local/bin:"*) ;;
  *) PATH="$HOME/.local/bin${PATH:+:$PATH}" ;;
esac
export PATH
# <<< z-pi-local-install PATH <<<
PATH_CONFIG
  } >> "$config_file"; then
    PATH_CONFIG_FAILED=1
    printf 'Avertissement : impossible de mettre à jour %s.\n' "$config_file" >&2
    return 0
  fi
  PATH_CONFIG_CHANGED=1
  log "PATH configuré dans ${config_file}"
}

ensure_fish_path_config() {
  local config_file="$1"
  mkdir -p "${config_file%/*}" || {
    PATH_CONFIG_FAILED=1
    printf 'Avertissement : impossible de créer %s.\n' "${config_file%/*}" >&2
    return 0
  }
  if path_config_exists "$config_file" fish; then
    PATH_CONFIG_PRESENT=1
    return 0
  fi
  if ! {
    [[ ! -s "$config_file" ]] || printf '\n'
    cat <<'FISH_PATH_CONFIG'
# >>> z-pi-local-install PATH >>>
if type -q fish_add_path
    fish_add_path --prepend "$HOME/.local/bin"
else if not contains -- "$HOME/.local/bin" $PATH
    set -gx PATH "$HOME/.local/bin" $PATH
end
# <<< z-pi-local-install PATH <<<
FISH_PATH_CONFIG
  } >> "$config_file"; then
    PATH_CONFIG_FAILED=1
    printf 'Avertissement : impossible de mettre à jour %s.\n' "$config_file" >&2
    return 0
  fi
  PATH_CONFIG_CHANGED=1
  log "PATH configuré dans ${config_file}"
}

configure_persistent_path() {
  local shell_name="${SHELL##*/}"
  local login_file zsh_dir fish_dir
  case "$shell_name" in
    bash)
      if [[ -f "${HOME}/.bash_profile" ]]; then
        login_file="${HOME}/.bash_profile"
      elif [[ -f "${HOME}/.bash_login" ]]; then
        login_file="${HOME}/.bash_login"
      elif [[ -f "${HOME}/.profile" ]]; then
        login_file="${HOME}/.profile"
      else
        login_file="${HOME}/.bash_profile"
      fi
      ensure_posix_path_config "$login_file"
      ensure_posix_path_config "${HOME}/.bashrc"
      ;;
    zsh)
      zsh_dir="${ZDOTDIR:-$HOME}"
      ensure_posix_path_config "${zsh_dir}/.zshenv"
      ;;
    fish)
      fish_dir="${XDG_CONFIG_HOME:-${HOME}/.config}/fish"
      ensure_fish_path_config "${fish_dir}/config.fish"
      ;;
    sh|dash|ash|ksh|mksh|pdksh|posh)
      ensure_posix_path_config "${HOME}/.profile"
      ;;
    csh|tcsh|nu|nushell|elvish|xonsh|'')
      PATH_CONFIG_SUPPORTED=0
      ;;
    *)
      PATH_CONFIG_SUPPORTED=0
      ;;
  esac
}

# Pi's standalone Node installer cannot change the parent shell's PATH.
add_pi_node_to_path
if [[ ! -x "${LOCAL_PREFIX}/bin/pi" ]] \
  || ! command -v node >/dev/null 2>&1 \
  || ! command -v npm >/dev/null 2>&1; then
  log 'Installation de Pi avec le script officiel (qui installe aussi Node.js/npm)'
  curl -fsSL https://pi.dev/install.sh | sh
fi
add_pi_node_to_path
command -v pi >/dev/null 2>&1 || die 'Pi est installé, mais la commande pi reste introuvable. Vérifiez que ~/.local/bin est dans PATH.'
for dependency in node npm; do
  command -v "$dependency" >/dev/null 2>&1 || die "${dependency} est introuvable après l’installation de Pi."
done

log 'Configuration du mode TUI regular par défaut'
mkdir -p "${HOME}/.pi/agent"
PI_SETTINGS_FILE="${HOME}/.pi/agent/settings.json" node <<'NODE'
const fs = require("node:fs");
const file = process.env.PI_SETTINGS_FILE;
let settings = {};

if (fs.existsSync(file)) {
  try {
    settings = JSON.parse(fs.readFileSync(file, "utf8"));
  } catch (error) {
    console.error(`Erreur : impossible de lire ${file} comme JSON : ${error.message}`);
    process.exit(1);
  }
  if (settings === null || typeof settings !== "object" || Array.isArray(settings)) {
    console.error(`Erreur : le contenu de ${file} doit être un objet JSON.`);
    process.exit(1);
  }
}

settings.tuiMode = "regular";
const temporaryFile = `${file}.${process.pid}.tmp`;
fs.writeFileSync(temporaryFile, `${JSON.stringify(settings, null, 2)}\n`, { mode: 0o600 });
fs.renameSync(temporaryFile, file);
NODE

log 'Installation des extensions Pi'
pi install npm:billion-context
pi install npm:pi-hermes-memory
pi install npm:pi-provider-litellm

log 'Installation du CLI Billion Context (commande bili)'
npm_config_prefix="$LOCAL_PREFIX" npm install --global billion-context
command -v bili >/dev/null 2>&1 || die 'La commande bili reste introuvable après l’installation de billion-context.'

log 'Installation du plugin Billion Context pour Pi'
bili plugin install pi

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/pi-skills.XXXXXXXX")"
trap 'rm -rf "$work_dir"' EXIT
archive="${work_dir}/z-skills.tar.gz"
staging="${work_dir}/extract"
mkdir -p "$staging"

log 'Téléchargement avec wget de l’archive z-skills'
wget --output-document="$archive" "$SKILLS_ARCHIVE_URL"

log 'Repérage des seuls répertoires skills demandés dans l’archive'
archive_listing="$(tar -tzf "$archive")" || die 'Impossible de lire la liste des fichiers de l’archive.'
archive_root="$(printf '%s\n' "$archive_listing" | awk -F/ '$2 == "skills" && $3 == "apex" { print $1; exit }')"
[[ -n "$archive_root" ]] || die 'Le dossier skills/apex est absent de l’archive.'
skills_root="${staging}/${archive_root}/skills"

better_skills=()
while IFS= read -r skill_name; do
  [[ -n "$skill_name" ]] && better_skills+=("$skill_name")
done < <(printf '%s\n' "$archive_listing" | awk -F/ -v root="$archive_root" '$1 == root && $2 == "skills" && $3 ~ /^better[^/]*$/ { print $3 }' | sort -u)
((${#better_skills[@]} > 0)) || die 'Aucun skill better* trouvé dans l’archive.'

archive_paths=(
  "${archive_root}/skills/apex"
  "${archive_root}/skills/impeccable"
  "${archive_root}/skills/dev-browser"
)
for skill_name in "${better_skills[@]}"; do
  archive_paths+=("${archive_root}/skills/${skill_name}")
done

log 'Extraction limitée aux répertoires skills demandés'
tar -xzf "$archive" -C "$staging" "${archive_paths[@]}"

selected_skills=(
  "$skills_root/apex"
  "$skills_root/impeccable"
  "$skills_root/dev-browser"
)
for skill_name in "${better_skills[@]}"; do
  selected_skills+=("$skills_root/$skill_name")
done

for skill_dir in "${selected_skills[@]}"; do
  [[ -d "$skill_dir" ]] || die "Skill absent de l’archive : ${skill_dir##*/}"
  skill_name="${skill_dir##*/}"
  destination="${SKILLS_DIR}/${skill_name}"
  if [[ -e "$destination" || -L "$destination" ]]; then
    log "Conflit : ${destination} existe déjà ; conservé sans modification."
  else
    cp -R "$skill_dir" "$destination"
    log "Installé : ${destination}"
  fi
done

configure_persistent_path
log 'Installation terminée.'
printf 'Pi : %s\n' "$(command -v pi)"
printf 'Skills : %s\n' "$SKILLS_DIR"
if ((PATH_CONFIG_FAILED)); then
  printf 'Ajoutez %s/bin à votre PATH dans le fichier de démarrage de votre shell, puis déconnectez-vous et reconnectez-vous (logout/login).\n' "$LOCAL_PREFIX"
elif ((PATH_CONFIG_CHANGED)); then
  printf 'PATH persistant configuré. Déconnectez-vous puis reconnectez-vous (logout/login), ou fermez et rouvrez votre terminal.\n'
elif ((PATH_CONFIG_PRESENT)); then
  printf 'Le PATH de %s/bin est déjà configuré ; aucun fichier n’a été modifié.\n' "$LOCAL_PREFIX"
elif ((PATH_CONFIG_SUPPORTED)); then
  printf 'Aucune modification du PATH n’était nécessaire.\n'
elif [[ ":${INITIAL_PATH}:" == *":${LOCAL_PREFIX}/bin:"* ]]; then
  printf 'Le PATH de %s/bin est déjà présent dans cette session.\n' "$LOCAL_PREFIX"
else
  printf 'Shell non reconnu (%s) : ajoutez %s/bin à son fichier de démarrage, puis déconnectez-vous et reconnectez-vous (logout/login).\n' "${SHELL:-non défini}" "$LOCAL_PREFIX"
fi
