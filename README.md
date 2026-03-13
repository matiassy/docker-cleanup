# docker-cleanup

Limpiador de imágenes Docker en loop: recorre los repos locales, mantiene las **N imágenes más nuevas por repo** y borra las viejas **si no están en uso** por contenedores.

> Nota: el contenedor se conecta al Docker del host mediante `/var/run/docker.sock`. Eso le da permisos “de Docker admin” sobre el host. Usalo solo en máquinas confiables.

## Cómo funciona (resumen)

- Lista repos de imágenes locales (`docker images`).
- Por cada repo:
  - Ordena imágenes por fecha de creación (más nuevas primero).
  - Mantiene las primeras `KEEP_IMAGES`.
  - Para el resto: si no están “en uso”, las borra.
- Al final corre `docker image prune -f` para limpiar huérfanas.
- Duerme `CLEAN_INTERVAL` y repite para siempre.

## Configuración (variables de entorno)

- `KEEP_IMAGES` (default: `2`): cuántas imágenes mantener por repo.
- `CLEAN_INTERVAL` (default: `7d`): cada cuánto correr la limpieza.
  - Formatos: `10s`, `30m`, `12h`, `7d`.
  - Si el formato no es válido, usa `7d`.
- `EXCLUDE_REPOS` (default: `rancher/,alpine,ubuntu,amazonlinux`): repos a ignorar.
  - Se pasa como lista separada por comas.
  - Se compara por **prefijo** (regex `^prefijo`). Ej: `rancher/` excluye `rancher/rancher-agent`.

## Uso con Docker Compose

Este repo incluye un `docker-compose.yml` listo.

1) Build de la imagen:

```sh
docker compose build
```

1) Levantar el servicio:

```sh
docker compose up -d
```

1) Ver logs:

```sh
docker compose logs -f
```

## Uso con Docker “a mano”

Build:

```sh
docker build -t docker-image-cleaner .
```

Run (con socket del host):

```sh
docker run --rm -it \
  --privileged \
  -e KEEP_IMAGES=2 \
  -e CLEAN_INTERVAL=7d \
  -e EXCLUDE_REPOS='rancher/,alpine,ubuntu,amazonlinux' \
  -v /var/run/docker.sock:/var/run/docker.sock \
  docker-image-cleaner
```

## Tips

- Para probar rápido sin esperar días: `CLEAN_INTERVAL=30s` o `5m`.
- Si querés que ignore un repo específico: agregalo a `EXCLUDE_REPOS`.

## Limitaciones conocidas

- El “en uso” se detecta comparando contra la columna `.Image` de `docker ps -a`. En algunos casos eso puede venir como `repo:tag` y no como ID. Si te interesa que sea 100% preciso, se puede ajustar esa parte.
# docker-cleanup
