# Build context: backend/

# Also used by tools/ to run Go commands without a local Go installation.
FROM golang:1.27.5-trixie AS toolchain
ENV GOTOOLCHAIN=local
WORKDIR /src

FROM toolchain AS build
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/veyrath-api ./cmd/api

FROM alpine:3.25.1
RUN adduser -D -H -u 10001 veyrath
COPY --from=build /out/veyrath-api /usr/local/bin/veyrath-api
USER 10001
EXPOSE 8080
ENTRYPOINT ["veyrath-api"]
CMD ["serve"]
