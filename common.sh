#!/system/bin/sh
# Funciones comunes del modulo "microfono secundario solamente".

STATE=${MIC_STATE:-/data/adb/mic_secundario}
LOG=$STATE/mic.log
CONF=$STATE/config.conf
ACTIONS=$STATE/actions.conf
ORIG=$STATE/original.tsv

# Nombres posibles de los controles del mezclador (separados por |).
# Se usan solo si no hay config.conf. El primero que exista se silencia.
CAND_PRIMARY_VOLUME='DEC1 Volume|ADC1 Volume|MIC1 Volume|Mic1 Volume|Main Mic Volume|MAIN_MIC Volume|DEC1 Boost'
CAND_PRIMARY_SWITCH='ADC1 Switch|DEC1 Switch|MIC1 Switch|Mic1 Switch|Main Mic Switch|MAIN_MIC Switch|DEC1 Switch'
CAND_SECONDARY_VOLUME='DEC2 Volume|ADC2 Volume|MIC2 Volume|Mic2 Volume|Second Mic Volume|DEC2 Boost'
CAND_SECONDARY_SWITCH='ADC2 Switch|DEC2 Switch|MIC2 Switch|Mic2 Switch|Second Mic Switch'

log() {
  mkdir -p "$STATE" 2>/dev/null
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG"
}

# Busca el binario tinymix del sistema.
init_tinymix() {
  TINYMIX=""
  for p in /system/bin/tinymix /vendor/bin/tinymix /system/xbin/tinymix /vendor/xbin/tinymix /data/adb/modules/tinymix/system/bin/tinymix; do
    if [ -x "$p" ]; then
      TINYMIX=$p
      return 0
    fi
  done
  if command -v tinymix >/dev/null 2>&1; then
    TINYMIX=$(command -v tinymix)
    return 0
  fi
  return 1
}

# Ejecuta tinymix sin ruido en la salida de error.
tm() {
  "$TINYMIX" "$@" 2>/dev/null
}

# Lee el valor actual de un control. Devuelve 1 si el control no existe.
ctl_value() {
  out=$(tm "$1") || return 1
  case "$out" in
    ""|*Invalid*|*invalid*|*Error*|*error*|*No\ such*|*usage:*|*Usage:*) return 1 ;;
  esac
  printf '%s\n' "$out" | head -n 1 | sed 's/^[^:]*: *//; s/ *(range[^)]*)//'
}

# Imprime uno por linea los controles candidatos que existen en el mezclador.
detect_list() {
  printf '%s\n' "$1" | tr '|' '\n' | while IFS= read -r n; do
    [ -n "$n" ] || continue
    if ctl_value "$n" >/dev/null; then
      printf '%s\n' "$n"
    fi
  done
}

# Genera la lista de acciones automatica (op<tab>control<tab>valor).
autodetect() {
  P=$(detect_list "$CAND_PRIMARY_VOLUME"; detect_list "$CAND_PRIMARY_SWITCH")
  S=$(detect_list "$CAND_SECONDARY_VOLUME"; detect_list "$CAND_SECONDARY_SWITCH")
  printf '%s\n' "$P" | while IFS= read -r c; do
    [ -n "$c" ] || continue
    # Nunca silenciar un control que tambien sea del microfono secundario.
    if printf '%s\n' "$S" | grep -Fxq -- "$c"; then
      continue
    fi
    printf 'mute\t%s\t\n' "$c"
  done
}

# Convierte config.conf (formato "mute Nombre" / "set Nombre Valor") a acciones.
parse_conf() {
  awk '
    { sub(/\r$/, "") }
    /^[ \t]*#/ { next }
    /^[ \t]*$/ { next }
    $1 == "mute" {
      sub(/^[ \t]*mute[ \t]+/, "")
      sub(/[ \t]+$/, "")
      if (length($0) > 0) printf "mute\t%s\t\n", $0
      next
    }
    $1 == "set" && NF >= 3 {
      val = $NF
      sub(/[ \t]+[^ \t]+$/, "")
      sub(/^[ \t]*set[ \t]+/, "")
      printf "set\t%s\t%s\n", $0, val
      next
    }
  ' "$1" > "$2"
}

# Guarda el valor original la primera vez que se toca un control.
save_original() {
  [ -f "$ORIG" ] || : > "$ORIG"
  if grep -Fq -- "$(printf '%s\t' "$1")" "$ORIG"; then
    return 0
  fi
  printf '%s\t%s\n' "$1" "$2" >> "$ORIG"
  log "valor original: $1 = $2"
}

# Silencia un control. Devuelve 0 si quedo silenciado.
mute_ctl() {
  name=$1
  cur=$(ctl_value "$name") || return 1
  case "$cur" in
    0|0\ *|Off|OFF|off|Mute|MUTE|mute) return 0 ;;
  esac
  save_original "$name" "$cur"
  tm "$name" 0
  new=$(ctl_value "$name")
  case "$new" in
    0|0\ *|Off|OFF|off|Mute|MUTE|mute) log "silenciado: $name (era $cur)"; return 0 ;;
  esac
  tm "$name" Off
  new=$(ctl_value "$name")
  case "$new" in
    0|0\ *|Off|OFF|off|Mute|MUTE|mute) log "silenciado: $name (era $cur)"; return 0 ;;
  esac
  log "ERROR: no se pudo silenciar $name (valor: $new)"
  return 1
}

# Aplica todas las acciones del archivo indicado.
apply_all() {
  while IFS="$(printf '\t')" read -r op name val; do
    [ -n "$op" ] || continue
    case "$op" in
      mute) mute_ctl "$name" ;;
      set)
        if [ -n "$name" ] && [ -n "$val" ]; then
          cur=$(ctl_value "$name") || continue
          if [ "$cur" != "$val" ]; then
            save_original "$name" "$cur"
            tm "$name" "$val"
            log "asignado: $name = $val (era $cur)"
          fi
        fi
        ;;
    esac
  done < "$1"
}
