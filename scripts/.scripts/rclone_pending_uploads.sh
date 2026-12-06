#!/bin/bash
# Lista los archivos de los montajes rclone que todavía no se subieron al
# servidor (marcados como "Dirty" en la caché VFS).
set -euo pipefail

function usage() {
    cat <<USAGE
Uso: ${0##*/} [-h|--help]

Códigos de salida: 0 sin pendientes, 1 hay pendientes, 2 error.
USAGE
}

case "${1:-}" in
    "") ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac

cache_dir="${RCLONE_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/rclone}"
meta_dir="$cache_dir/vfsMeta"

if [ ! -d "$meta_dir" ]; then
    echo "No existe la caché VFS: $meta_dir" >&2
    exit 2
fi

# La lista pasa por un archivo temporal para no perder los errores de find.
list=$(mktemp)
trap 'rm -f "$list"' EXIT
if ! find "$meta_dir" -type f -print0 > "$list"; then
    echo "No se pudo recorrer $meta_dir" >&2
    exit 2
fi

count=0
total=0
while IFS= read -r -d '' meta; do
    status=0
    grep -q '"Dirty": true' "$meta" || status=$?
    if [ "$status" -eq 1 ]; then
        continue
    elif [ "$status" -ne 0 ]; then
        # rclone puede borrar la entrada mientras se recorre la caché.
        [ -e "$meta" ] || continue
        echo "No se pudo leer $meta" >&2
        exit 2
    fi

    name="${meta#"$meta_dir"/}"
    data="$cache_dir/vfs/$name"
    if size=$(stat -c %s -- "$data" 2>/dev/null); then
        total=$((total + size))
        human=$(numfmt --to=iec-i --suffix=B "$size")
    else
        human="sin datos"
    fi
    printf '%10s  %s\n' "$human" "$name"
    count=$((count + 1))
done < "$list"

if [ "$count" -eq 0 ]; then
    echo "Sin subidas pendientes."
    exit 0
fi

echo "Pendientes: $count archivo(s), $(numfmt --to=iec-i --suffix=B "$total")"
exit 1
