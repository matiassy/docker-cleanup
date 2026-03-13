FROM alpine:3.20

RUN apk add --no-cache docker-cli bash coreutils

COPY cleanup.sh /cleanup.sh
RUN chmod +x /cleanup.sh

CMD ["/cleanup.sh"]
