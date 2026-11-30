#!/usr/bin/env bash
set -Eeuo pipefail

# Installe Pi dans ~/.local et les skills demandées dans ~/.agents/skills.
# Les extensions sont ajoutées à la configuration Pi via la CLI `pi`.

readonly SKILLS_ARCHIVE_URL='https://codeload.github.com/zuzu59/z-skills/tar.gz/refs/heads/master'
readonly LOCAL_PREFIX="${HOME}/.local"
readonly SKILLS_DIR="${HOME}/.agents/skills"

log() { printf '\n==> %s\n' "$*"; }
die() { printf 'Erreur : %s\n' "$*" >&2; exit 1; }

for dependency in curl wget tar awk sort mkdir mktemp cp; do
  command -v "$dependency" >/dev/null 2>&1 || die "La commande ${dependency} est requise."
done

mkdir -p "$LOCAL_PREFIX/bin" "$SKILLS_DIR"
export PATH="$LOCAL_PREFIX/bin:$PATH"

add_pi_node_to_path() {
  local pi_node_bin="${XDG_DATA_HOME:-${HOME}/.local/share}/pi-node/current/bin"
  if [[ -x "${pi_node_bin}/node" ]]; then
    case ":${PATH}:" in
      *":${pi_node_bin}:"*) ;;
      *) export PATH="${pi_node_bin}:${PATH}" ;;
    esac
  fi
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

log 'Installation terminée.'
printf 'Pi : %s\n' "$(command -v pi)"
printf 'Skills : %s\n' "$SKILLS_DIR"
printf 'Si nécessaire, ajoutez %s/bin à votre PATH.\n' "$LOCAL_PREFIX"
