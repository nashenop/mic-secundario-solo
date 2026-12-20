#!/system/bin/sh
# Ayuda manual: muestra los controles detectados y crea una configuracion
# de ejemplo. Uso: su -c "sh /data/adb/modules/mic_secundario/scan.sh"

MODDIR=${0%/*}
. "$MODDIR/common.sh"

if ! init_tinymix; then
  echo "ERROR: no se encontro tinymix en el sistema."
  exit 1
fi
echo "tinymix: $TINYMIX"
echo
echo "=== Controles del microfono principal detectados ==="
autodetect > "$STATE/actions.conf"
while IFS="$(printf '\t')" read -r op name val; do
  [ -n "$op" ] || continue
  printf '  mute %-30s (valor actual: %s)\n' "$name" "$(ctl_value "$name")"
  printf 'mute %s\n' "$name" >> "$STATE/config.ejemplo.conf"
done < "$ACTIONS"
echo
echo "=== Controles del microfono secundario detectados ==="
detect_list "$CAND_SECONDARY_VOLUME"
detect_list "$CAND_SECONDARY_SWITCH" | while IFS= read -r c; do
  printf '  %s (valor actual: %s)\n' "$c" "$(ctl_value "$c")"
done
echo
echo "Configuracion de ejemplo: $STATE/config.ejemplo.conf"
echo "Copia ese archivo a $STATE/config.conf y editalo si hace falta."
