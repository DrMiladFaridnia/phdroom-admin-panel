# PhdRoom Admin

Flutter client for PhdRoom administration and educational workflows. The
application has web and native targets and consumes the PhdRoom API. Its
API and asset origins are compiled into web and mobile builds.

## Run the web client in Docker

Start the PhdRoom API first from its repository, then run:

```sh
docker compose -f compose.web.local.yaml up --build
```

Open `http://127.0.0.1:18106`. Set `API_BASE_URL`, `SERVER_ASSET_BASE`,
`PUBLIC_SITE_BASE`, or `PUB_HOSTED_URL` in the build environment when using
different origins or a different reachable Dart package mirror.
`API_BASE_URL` must be reachable from the browser. Android and iOS builds
remain native platform artifacts.
