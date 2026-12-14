[![CI](https://github.com/yunusisro/devops-intern-final/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/yunusisro/devops-intern-final/actions/workflows/ci.yml)

# DevOps Intern Final Assessment

**Author:** Yunus Israr  **Submission date:** 2026-12-14

## Architecture
```
 git push/PR --> GitHub Actions --> GHCR image --> Nomad (docker) --> container logs --> Promtail --> Loki --> Grafana
                 lint/build/test    :<sha>,:latest   + Consul check                       (docker.sock)
```
Each stage consumes the previous one: CI builds `app/`, publishes it to `ghcr.io/yunusisro/devops-intern-final`, Nomad deploys that tag, and Promtail ships the container's stdout (NGINX access logs) to Loki.

## Prerequisites
| Tool | Version |
|---|---|
| Docker | 27.x |
| Nomad | 1.9.x |
| Consul | 1.20.x |
| ShellCheck | 0.10.x |

## Quick Start
```sh
git clone https://github.com/yunusisro/devops-intern-final.git && cd devops-intern-final
docker build --build-arg BUILD_SHA=$(git rev-parse --short HEAD) -t devops-intern-final:local app
docker run -d --name app -p 8080:8080 devops-intern-final:local
./scripts/healthcheck.sh
curl -i localhost:8080/healthz
docker rm -f app
```

## Task 1 - Source control
Feature branches, conventional commits, PRs merged into `main`, tag `v1.0.0`. See `git log --oneline --graph`.

## Task 2 - Scripts
`scripts/sysinfo.sh` and `scripts/healthcheck.sh` (POSIX sh; `pipefail` is enabled where the shell supports it). Both are executable in Git. Sample output:
```
$ ./scripts/healthcheck.sh http://localhost:1
FAIL: could not connect to http://localhost:1       (exit 1)
$ ./scripts/sysinfo.sh
== Host report ==
User:      root (effective UID 0)
Hostname:  vm
Kernel:    6.18.44-fc-v1607
...
```
Run `shellcheck scripts/*.sh` and paste the (clean) result here: **TODO**

## Task 3 - Container
```sh
docker build --build-arg BUILD_SHA=$(git rev-parse --short HEAD) -t devops-intern-final:local app
docker run -d --name app -p 8080:8080 devops-intern-final:local
docker images devops-intern-final:local
curl -i localhost:8080/ ; curl -i localhost:8080/healthz
```
Image size: 48.2 MB (limit 60 MB). curl localhost:8081/healthz returned HTTP 200 with body ok and header X-Build-Sha 55c2fc2. healthcheck.sh printed: OK: http://localhost:8081 returned HTTP 200. docker exec app id printed uid=101(nginx), so it runs as non-root. Host port 8081 was used because 8080 was busy on my machine.
Design: pinned `nginx:1.27-alpine`, `USER nginx`, all writable paths in `/tmp`, port 8080, `HEALTHCHECK` on `/healthz`, `BUILD_SHA` in the page and `X-Build-Sha` header.

## Task 4 - CI
`.github/workflows/ci.yml`: lint -> build -> test -> publish (main pushes only). Token permissions are `contents: read`, with `packages: write` only in `publish`. The test job fails the pipeline if `healthcheck.sh` does not get 200. Link to green run: **TODO**.

## Task 5 - Nomad
```sh
nomad job validate -var image_tag=<sha> nomad/nginx-app.nomad.hcl
nomad job plan     -var image_tag=<sha> nomad/nginx-app.nomad.hcl
nomad job run      -var image_tag=<sha> nomad/nginx-app.nomad.hcl
nomad job status nginx-app
```
Output: **TODO - paste the real output, including a healthy allocation.** Set `image_repo` default to your lowercase GHCR path. Resources are 100 MHz / 64 MB as specified (no deviation). If the GHCR package is private, add Docker auth to the Nomad client or make the package public.

## Task 6 - Loki
See [monitoring/loki_setup.md](monitoring/loki_setup.md). Screenshot: **TODO** `![Grafana Explore](docs/screenshots/loki-explore.png)`

## Troubleshooting
**TODO - list at least three failures you actually encountered, with fix.** Do not copy placeholders.

## Known limitations
- Single Nomad node, no TLS, no ACLs.
- Grafana runs with anonymous admin; local use only.
- Promtail reads the Docker socket, which is highly privileged.
- Image tag `latest` is published but Nomad deploys by SHA.
- No metrics, alerting or log retention tuning.
