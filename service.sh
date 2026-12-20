#!/system/bin/sh
# Modulo: microfono secundario solamente.
# KernelSU ejecuta este script al final del arranque (late_start service).

MODDIR=${0%/*}
. "$MODDIR/common.sh"

mkdir -p "$STATE"
: > "$LOG"
log "servicio iniciado"

# Esperar a que termine el arranque.
i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 150 ]; do
  sleep 2
  i=$((i + 1))
done
sleep 10

if ! init_tinymix; then
  log "ERROR: no se encontro tinymix. Instala un modulo que lo incluya y reinicia."
  exit 0
fi
log "tinymix=$TINYMIX"

# Preparar acciones: config.conf del usuario o deteccion automatica.
: > "$ACTIONS"
if [ -s "$CONF" ] && grep -qE '^[[:space:]]*(mute|set)[[:space:]]+' "$CONF"; then
  parse_conf "$CONF" "$ACTIONS"
  log "usando configuracion: $CONF"
else
  autodetect > "$ACTIONS"
  log "usando deteccion automatica"
fi

if [ -s "$ACTIONS" ]; then
  log "acciones:"
  while IFS="$(printf '\t')" read -r op name val; do
    [ -n "$op" ] && log "  $op $name $val"
  done < "$ACTIONS"
else
  log "ERROR: no se encontro ningun control del microfono principal. Crea $CONF a mano."
fi

# Aplicar y vigilar: el HAL de audio puede reescribir los controles.
while :; do
  apply_all "$ACTIONS"
  [ -n "$MIC_ONCE" ] && break
  sleep 5
done
