FROM bash:3.2
RUN apk add --no-cache git && adduser -D visitor
USER visitor
