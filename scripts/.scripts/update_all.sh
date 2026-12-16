#!/bin/bash
set -e

# Colores
BOLD=$(tput bold)
GREEN=$(tput setaf 2)
BLUE=$(tput setaf 4)
YELLOW=$(tput setaf 3)
RED=$(tput setaf 1)
RESET=$(tput sgr0)

function usage() {
    cat <<EOF
Uso: ${0##*/} [opciones]

Opciones:
  -n, --dry-run   Solo lista las actualizaciones disponibles, sin instalar nada.
  -h, --help      Muestra esta ayuda.
EOF
}

# --- REPORTE DE ACTUALIZACIONES PENDIENTES (dry-run) ---
# Imprime la lista de una sección con su subtotal y deja el conteo en SECTION_COUNT.
function print_section() {
    local updates="$1"
    SECTION_COUNT=0
    if [ -n "$updates" ]; then
        echo "$updates"
        SECTION_COUNT=$(wc -l <<< "$updates")
    else
        echo "Sin actualizaciones."
    fi
    echo -e "${BOLD}Subtotal: ${SECTION_COUNT} paquete(s)${RESET}"
}

# Solo consulta; no requiere sudo ni modifica la base de datos de pacman.
function dry_run_report() {
    local total=0

    echo "${BOLD}${BLUE}=== Actualizaciones disponibles (dry-run) ===${RESET}"

    # Repos oficiales: checkupdates (pacman-contrib) sincroniza en una db temporal.
    echo -e "\n${BOLD}${YELLOW}[1/3] Repositorios oficiales...${RESET}"
    if command -v checkupdates &> /dev/null; then
        # checkupdates devuelve 2 cuando no hay actualizaciones: no es un error.
        print_section "$(checkupdates 2>/dev/null || true)"
        total=$((total + SECTION_COUNT))
    else
        echo -e "${YELLOW}⚠️ 'checkupdates' no disponible. Instalar con: sudo pacman -S pacman-contrib${RESET}"
    fi

    # AUR: paru -Qua consulta sin tocar el sistema.
    echo -e "\n${BOLD}${YELLOW}[2/3] AUR...${RESET}"
    if command -v paru &> /dev/null; then
        print_section "$(paru -Qua 2>/dev/null || true)"
        total=$((total + SECTION_COUNT))
    else
        echo -e "${YELLOW}⚠️ 'paru' no instalado. Se reconstruiría al ejecutar sin --dry-run.${RESET}"
    fi

    # Flatpak
    echo -e "\n${BOLD}${YELLOW}[3/3] Flatpak...${RESET}"
    if command -v flatpak &> /dev/null; then
        print_section "$(flatpak remote-ls --updates --columns=application,version 2>/dev/null || true)"
        total=$((total + SECTION_COUNT))
    else
        echo -e "${YELLOW}⚠️ 'flatpak' no instalado.${RESET}"
    fi

    echo -e "\n${BOLD}${GREEN}Total de paquetes con actualización: ${total}${RESET}"
    echo -e "${BLUE}Nada fue modificado (dry-run).${RESET}"
}

DRY_RUN=false
for arg in "$@"; do
    case "$arg" in
        -n|--dry-run) DRY_RUN=true ;;
        -h|--help) usage; exit 0 ;;
        *)
            echo -e "${RED}Opción desconocida: $arg${RESET}" >&2
            usage >&2
            exit 1
            ;;
    esac
done

if [ "$DRY_RUN" = true ]; then
    dry_run_report
    exit 0
fi

# pide los permisos de sudo
sudo -v

# Mantener el sudo "vivo" en segundo plano de forma robusta
# Usamos un bucle infinito simple que solo refresca el token cada 60 segundos.
# Al usar 'disown', lo separamos completamente del flujo de procesos de yay/makepkg.
while true; do 
    sudo -n true 2>/dev/null
    sleep 60
done &
SUDO_KEEP_ALIVE_PID=$!

# Asegurar que el bucle muera SÍ O SÍ cuando el script termine (con éxito o por error)
trap 'kill "$SUDO_KEEP_ALIVE_PID" 2>/dev/null' EXIT

# --- FUNCIÓN DE AUTOREPARACIÓN ---
function fix_paru() {
    echo -e "${RED}⚠️  Detectado fallo en PARU. Iniciando protocolo de reparación...${RESET}"
    
    # 1. Asegurar herramientas de compilación
    sudo pacman -S --needed --noconfirm git base-devel
    
    # 2. Limpieza de versiones conflictivas previas
    sudo pacman -Rns --noconfirm paru paru-git paru-bin 2>/dev/null || true
    
    # 3. Preparar entorno limpio en /tmp (RAM)
    WORK_DIR=$(mktemp -d)
    echo "🔧 Clonando paru-bin en $WORK_DIR..."
    git clone https://aur.archlinux.org/paru-bin.git "$WORK_DIR/paru-bin"
    
    # 4. Compilar e instalar
    cd "$WORK_DIR/paru-bin"
    echo "🔨 Compilando paru-bin..."
    makepkg -si --noconfirm
    
    # 5. Limpieza
    cd ~
    rm -rf "$WORK_DIR"
    echo -e "${GREEN}✅ PARU ha sido reconstruido exitosamente.${RESET}"
}

# --- SNAPSHOTS DE RESTAURACION ---
SNAPPER_CONFIG="root"
SNAPSHOT_DESC="update_all"
# Antigüedad máxima en horas (60 = 2.5 días). Se puede sobrescribir por entorno.
MAX_SNAPSHOT_AGE_HOURS="${MAX_SNAPSHOT_AGE_HOURS:-60}"

if ! [[ "$MAX_SNAPSHOT_AGE_HOURS" =~ ^[1-9][0-9]*$ ]]; then
    echo -e "${RED}❌ MAX_SNAPSHOT_AGE_HOURS debe ser un número entero de horas.${RESET}" >&2
    exit 1
fi

# Existe solo mientras una ejecución no haya terminado con éxito; guarda el número
# de su snapshot. Persiste tras reinicios.
STATE_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/update_all/pending_snapshot"
PENDING_SNAPSHOT=""

# Devuelve "numero|fecha" (UTC, ISO) de cada snapshot de este script.
function list_own_snapshots() {
    sudo snapper --utc --iso -c "$SNAPPER_CONFIG" list --columns number,date,description 2>/dev/null |
        awk -F'[|│]' -v desc="$SNAPSHOT_DESC" '
            NR > 2 {
                num = $1; date = $2; dsc = $3
                gsub(/^[ \t]+|[ \t]+$/, "", num)
                gsub(/^[ \t]+|[ \t]+$/, "", date)
                gsub(/^[ \t]+|[ \t]+$/, "", dsc)
                if (dsc == desc && num ~ /^[0-9]+$/) print num "|" date
            }'
}

# Borra los snapshots de este script con más de MAX_SNAPSHOT_AGE_HOURS horas.
function prune_snapshots() {
    local cutoff num date created
    local a_borrar=()
    cutoff=$(( $(date +%s) - MAX_SNAPSHOT_AGE_HOURS * 3600 ))

    while IFS='|' read -r num date; do
        # El snapshot de una ejecución incompleta nunca se borra.
        if [ "$num" = "$PENDING_SNAPSHOT" ]; then
            continue
        fi
        # Ante una fecha ilegible se conserva el snapshot.
        if [ -z "$date" ] || ! created=$(date -u -d "$date" +%s 2>/dev/null); then
            echo -e "${YELLOW}⚠️ Fecha ilegible en el snapshot #${num}; se conserva.${RESET}"
        elif [ "$created" -lt "$cutoff" ]; then
            a_borrar+=("$num")
        fi
    done < <(list_own_snapshots)

    if [ "${#a_borrar[@]}" -eq 0 ]; then
        return 0
    fi

    echo "🧹 Borrando snapshots de '$SNAPSHOT_DESC' con más de ${MAX_SNAPSHOT_AGE_HOURS}h: ${a_borrar[*]}"
    sudo snapper -c "$SNAPPER_CONFIG" delete "${a_borrar[@]}" ||
        echo -e "${YELLOW}⚠️ No se pudieron borrar snapshots antiguos.${RESET}"
}

# Deja en PENDING_SNAPSHOT el snapshot de una ejecución incompleta, si aún existe.
function load_pending_snapshot() {
    local num
    [ -r "$STATE_FILE" ] || return 0
    num=$(< "$STATE_FILE")
    if list_own_snapshots | grep -q "^${num}|"; then
        PENDING_SNAPSHOT="$num"
    fi
}

# Crea el snapshot previo a la actualizacion. Si falla, aborta el script.
function create_snapshot() {
    local num
    if ! num=$(sudo snapper -c "$SNAPPER_CONFIG" create --type single --print-number \
                    --description "$SNAPSHOT_DESC" 2>&1); then
        echo -e "${RED}❌ Error creando el snapshot: ${num}${RESET}" >&2
        exit 1
    fi
    mkdir -p "${STATE_FILE%/*}"
    echo "$num" > "$STATE_FILE"
    echo -e "${GREEN}📸 Snapshot #${num} creado ('${SNAPSHOT_DESC}').${RESET}"
}

# --- AVISO DE REINICIO ---
# Informa si lo que está cargado en memoria ya no coincide con lo instalado.
function check_reboot() {
    local loaded installed
    if [ -r /sys/module/nvidia/version ]; then
        loaded=$(< /sys/module/nvidia/version)
        if ! installed=$(pacman -Q nvidia-utils 2>/dev/null); then
            echo -e "${YELLOW}⚠️ No se pudo consultar la versión de nvidia-utils.${RESET}"
        else
            installed=${installed#* }
            installed=${installed%-*}
            if [ "$loaded" != "$installed" ]; then
                echo -e "${RED}🔁 Reinicio requerido: NVIDIA ${loaded} -> ${installed}${RESET}"
            fi
        fi
    fi

    # Los módulos conservados por kernel-modules-hook no pertenecen a ningún paquete.
    if ! pacman -Qqo "/usr/lib/modules/$(uname -r)/vmlinuz" &> /dev/null; then
        echo -e "${RED}🔁 Reinicio requerido: el kernel en ejecución fue reemplazado.${RESET}"
    fi
}

if ! command -v snapper &> /dev/null; then
    echo -e "${RED}❌ 'snapper' no está instalado; no se puede crear el punto de restauración.${RESET}" >&2
    exit 1
fi

echo "${BOLD}${BLUE}=== Mantenimiento Automatizado de Arch ===${RESET}"

# Punto de restauracion (snapper). Solo gestiona snapshots propios de este script,
# identificados por su descripcion; los de snap-pac quedan intactos.
echo -e "\n${BOLD}${YELLOW}[0/4] Creando punto de restauración...${RESET}"
load_pending_snapshot
if [ -n "$PENDING_SNAPSHOT" ]; then
    echo -e "${YELLOW}⚠️ La ejecución anterior no terminó; se conserva el snapshot #${PENDING_SNAPSHOT} y no se crea otro.${RESET}"
else
    create_snapshot
fi
prune_snapshots

# 1. Keyring y Dependencias Base (Vital)
echo -e "\n${BOLD}${YELLOW}[1/4] Actualizando Llaves y Base-Devel...${RESET}"
# -Sy solo para los keyrings; el -Su inmediato evita dejar una actualización parcial.
sudo pacman -Sy --needed --noconfirm archlinux-keyring cachyos-keyring
sudo pacman -Su --needed --noconfirm git base-devel ||
    echo -e "${YELLOW}⚠️ Falló la actualización previa; se reintenta en el paso [2/4].${RESET}"

# 2. Sistema (repositorios oficiales) con pacman
echo -e "\n${BOLD}${YELLOW}[2/4] Actualizando el Sistema (repos oficiales)...${RESET}"
if [ -t 0 ]; then
    # Interactivo: sin --noconfirm, para poder resolver a mano los conflictos
    # entre paquetes (--noconfirm responde el default (N) y aborta el script).
    sudo pacman -Syu --noconfirm || sudo pacman -Syu
else
    # Un conflicto de paquetes requiere decidir qué se desinstala: no se resuelve
    # automáticamente. Se aborta con un mensaje accionable en vez de morir por 'set -e'.
    if ! sudo pacman -Syu --noconfirm; then
        echo -e "${RED}❌ Falló la actualización (posible conflicto de paquetes). Ejecutar 'sudo pacman -Syu' en una terminal interactiva para resolverlo.${RESET}" >&2
        exit 1
    fi
fi

# 3. Flatpak
echo -e "\n${BOLD}${YELLOW}[3/4] Actualizando Flatpaks...${RESET}"
flatpak update -y

# 4. AUR con paru
echo -e "\n${BOLD}${YELLOW}[4/4] Iniciando actualización de paquetes de AUR...${RESET}"

if [ -t 0 ]; then
    # Consola interactiva: Verificamos integridad de paru
    if ! command -v paru &> /dev/null; then
        fix_paru
    fi

    # Notificación al usuario de que se requiere acción en la terminal
    echo -e "${BLUE}🔔 Se requiere interacción en la terminal para revisar y aceptar los cambios...${RESET}"
    notify-send --expire-time=15000 --urgency=normal "Actualización del Sistema" "Paru requiere tu intervención en la terminal para continuar." 2>/dev/null || true
    echo -e "\a" # Sonido de campana

    # '-a' restringe la operación al AUR: los repos oficiales ya los actualizó
    # pacman en el paso [2/4]. Interactivo para revisar diffs y aceptar uno a uno.
    paru -Sua
else
    # Consola no interactiva: evitar actualizaciones del AUR por completo
    echo -e "${YELLOW}⚠️ Consola no interactiva detectada. Omitiendo actualizaciones del AUR.${RESET}"
fi

pnpm -g update
pnpm store prune
pnpm cache delete


# Reiniciar servicios obsoletos (needrestart) mientras la caché de sudo sigue activa
sudo needrestart

sudo paccache -r || true

# Recompilar plugins de Hyprland (hyprpm) al final del todo.
# Como hyprpm puede invalidar la caché de sudo, lo ejecutamos al final para no afectar otros comandos.
echo -e "\n${BOLD}${YELLOW}Recompilando plugins de Hyprland...${RESET}"
# TODO: checkear antes de actualizar hyprland si todos los plugins ya soportan la nueva version
hyprpm update || true

# Llegar hasta aquí implica éxito (set -e): la próxima ejecución crea un snapshot nuevo.
rm -f "$STATE_FILE"

echo -e "\n${BOLD}${GREEN}✅ Sistema actualizado y limpio.${RESET}"
check_reboot
notify-send --expire-time=7000 "Update Completo" "Arch Linux actualizado y verificado." 2>/dev/null || true



