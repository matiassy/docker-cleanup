#!/bin/sh

set -e

KEEP=${KEEP_IMAGES:-2}
INTERVAL_RAW=${CLEAN_INTERVAL:-7d}
EXCLUDES=${EXCLUDE_REPOS:-"rancher/,alpine,ubuntu,amazonlinux"}

parse_interval() {
    VALUE=$(echo "$1" | sed -E 's/[a-zA-Z]+//g')
    UNIT=$(echo "$1" | sed -E 's/[0-9]+//g')

    case "$UNIT" in
        s) echo $VALUE ;;
        m) echo $((VALUE*60)) ;;
        h) echo $((VALUE*3600)) ;;
        d) echo $((VALUE*86400)) ;;
        *) echo 604800 ;;
    esac
}

INTERVAL=$(parse_interval "$INTERVAL_RAW")

echo "Intervalo de limpieza: $INTERVAL segundos"
echo "Imagenes que mantiene por repo: $KEEP"
echo "Repos excluidos: $EXCLUDES"
echo ""

while true; do

    REMOVED=0
    REPOS=0

    echo "===================================="
    echo " Limpieza de imagenes Docker"
    date
    echo "===================================="

    USED_IMAGES=$(docker ps -a --format '{{.Image}}')

    for repo in $(docker images --format "{{.Repository}}" | sort -u); do

        [ "$repo" = "<none>" ] && continue

        SKIP=0
        for ex in $(echo $EXCLUDES | tr ',' ' '); do
            echo "$repo" | grep -q "^$ex" && SKIP=1
        done

        [ "$SKIP" = "1" ] && continue

        REPOS=$((REPOS+1))

        echo ""
        echo "Repo: $repo"

        COUNT=0

        IMAGES=$(docker images "$repo" \
            --format "{{.ID}}|{{.Tag}}|{{.CreatedAt}}" \
            | sort -t'|' -k3 -r)

        while IFS='|' read IMG_ID TAG CREATED; do

            [ -z "$IMG_ID" ] && continue

            COUNT=$((COUNT+1))

            if [ "$COUNT" -le "$KEEP" ]; then
                echo "  ✓ mantiene: $repo:$TAG ($IMG_ID)"
                continue
            fi

            if echo "$USED_IMAGES" | grep -q "$IMG_ID"; then
                echo "  → en uso: $repo:$TAG ($IMG_ID)"
                continue
            fi

            echo "  ✗ borrando: $repo:$TAG ($IMG_ID)"
            docker rmi -f "$IMG_ID" >/dev/null 2>&1 || true

            REMOVED=$((REMOVED+1))

        done <<EOF
$IMAGES
EOF

    done

    docker image prune -f >/dev/null

    echo ""
    echo "===================================="
    echo "Resumen"
    echo "Repos revisados: $REPOS"
    echo "Imagenes borradas: $REMOVED"
    echo "===================================="
    echo ""

    echo "Proxima limpieza en $INTERVAL segundos"
    echo ""

    sleep $INTERVAL

done

