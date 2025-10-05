#!/bin/sh
# make_install_no_termux.sh
# Descarga el instalador original y genera una copia sin la comprobación "Termux".
# ADVERTENCIA: revisar siempre el resultado antes de ejecutarlo.

ORIG_URL="https://raw.githubusercontent.com/IntelectoDev/ElementManager/refs/heads/master/install.sh"
OUT="install_no_termux.sh"
TMP="install_orig.tmp"

set -e

echo "Descargando script original..."
curl -sSL "$ORIG_URL" -o "$TMP"
if [ ! -s "$TMP" ]; then
  echo "Error: no se pudo descargar el archivo original."
  exit 2
fi

echo "Generando $OUT (eliminando bloque de comprobación de Termux)..."

# Estrategia:
# 1) Eliminamos bloques if...fi que contengan la palabra 'termux' o la ruta /data/data/com.termux
# 2) Eliminamos líneas que contengan mensajes evidentes y 'exit 1' usados para abortar por no ser Termux.
# Usamos awk para detectar y saltar bloques if..fi que contienen 'termux' o '/data/data/com.termux'.

awk '
  BEGIN {skip=0; in_if=0; buf=""}
  {
    line=$0
    # Detectamos inicio de if
    if (match(line, /^[[:space:]]*if[[:space:]]/)) {
      in_if=1
      buf=line "\n"
      next
    }
    if (in_if) {
      buf = buf line "\n"
      # si alguna línea del bloque contiene termux o /data/data/com.termux, marcamos skip_block
      if (tolower(line) ~ /termux/ || line ~ /\/data\/data\/com.termux/) {
        skip=1
      }
      # fin del if-block
      if (match(line, /^[[:space:]]fi[[:space:]]$/)) {
        if (skip) {
          # descartamos buffer (no imprimimos)
          skip=0
          buf=""
          in_if=0
          next
        } else {
          # imprimimos buffer
          printf "%s", buf
          buf=""
          in_if=0
          next
        }
      }
      next
    }
    # Si no estamos en un if, imprimir la línea salvo que sea un mensaje de abort o exit 1 aislado por termux
    # Filtrar líneas de mensaje que llaman a Termux y exits relacionados
    if (tolower(line) ~ /este script debe ejecutarse en termux/ || tolower(line) ~ /por favor instala termux/ ) {
      next
    }
    if (line ~ /^[[:space:]]exit[[:space:]]+1[[:space:]]$/) {
      # omitimos exits solitarios que normalmente abortan por no estar en Termux
      next
    }
    print line
  }
' "$TMP" > "$OUT".tmp

# Si awk produjo algo vacío, no sobrescribimos
if [ ! -s "$OUT".tmp ]; then
  echo "Error: el procesamiento produjo un archivo vacío. El original está en $TMP"
  exit 3
fi

# Añadimos permiso de ejecución
mv "$OUT".tmp "$OUT"
chmod +x "$OUT"

echo "Hecho. Archivo generado: $OUT"
echo ""
echo "Sugerencia: revisa el archivo antes de ejecutarlo:"
echo "  less $OUT"
echo ""
echo "Si quieres, sube $OUT a GitHub y me pasas el link para que lo analice y diga qué partes podrían fallar en iSH."