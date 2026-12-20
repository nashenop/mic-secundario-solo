# Microfono secundario solamente

Modulo de KernelSU para el Galaxy A23 4G (SM-A235F/M) con One UI 7.
Silencia el microfono principal y deja activo el microfono secundario.

## Como funciona

- Al iniciar, `service.sh` busca el control del microfono principal en el
  mezclador de audio con `tinymix` y lo pone a cero (o en `Off`).
- Un bucle cada 5 segundos vuelve a aplicar el cambio, porque el sistema de
  audio puede reescribir los controles al iniciar una grabacion.
- Los valores originales se guardan en `/data/adb/mic_secundario/original.tsv`.
- Los registros se guardan en `/data/adb/mic_secundario/mic.log`.

## Instalacion

1. Descarga `mic_secundario.zip` de este repositorio.
2. Instala el ZIP desde KernelSU y reinicia.

No hace falta `customize.sh` en el ZIP; si tu gestor lo pide, incluyelo.

## Requisito: tinymix

El modulo necesita `tinymix`. Si no esta en `/system/bin`, `/vendor/bin` o
`/system/xbin`, el registro mostrara:

```
ERROR: no se encontro tinymix.
```

Comprueba con `su -c "which tinymix"`. Si no aparece, instala un modulo de
tinyalsa que lo incluya.

## Si no detecta los controles

Ejecuta como root:

```
su -c "sh /data/adb/modules/mic_secundario/scan.sh"
```

Ese script lista los controles detectados y crea
`/data/adb/mic_secundario/config.ejemplo.conf`. Copialo a
`/data/adb/mic_secundario/config.conf`, editalo y reinicia.

Formato de `config.conf` (una orden por linea):

```
# Silenciar un control (volumen a 0 o interruptor a Off)
mute DEC1 Volume
mute ADC1 Switch

# Forzar un valor (experimental)
set DEC1 MUX ADC2
```

La linea `set` es experimental: sirve para cambiar el enrutado del
microfono (por ejemplo, que el camino principal use el convertidor del
microfono secundario). Pruebala solo si sabes que control y valor
necesitas; un valor incorrecto puede dejar el audio sin sonido.

## Desinstalacion

Desinstala el modulo desde KernelSU y reinicia. Al reiniciar, el mezclador
vuelve a su estado original.

## Limitacion importante

Silenciar el microfono principal no obliga a todas las aplicaciones a usar
el secundario. Las apps que piden "microfono principal" pueden grabar
silencio. El modulo quita el microfono principal y mantiene el secundario
activo; si una app concreta no cambia de microfono, usa la linea `set`
(experimental) o el selector de microfono de la app.
