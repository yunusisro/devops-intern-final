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
| Docker | 25.0.3 |
| Nomad | 2.1.1 |
| Consul | 2.1.1 |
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
ShellCheck and hadolint run in the `lint` job of CI and pass with no errors (see the Actions tab).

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
`.github/workflows/ci.yml`: lint -> build -> test -> publish (main pushes only). Token permissions are `contents: read`, with `packages: write` only in `publish`. The test job fails the pipeline if `healthcheck.sh` does not get 200. Green runs: https://github.com/yunusisro/devops-intern-final/actions

## Task 5 - Nomad
```sh
nomad job validate -var image_tag=<sha> nomad/nginx-app.nomad.hcl
nomad job plan     -var image_tag=<sha> nomad/nginx-app.nomad.hcl
nomad job run      -var image_tag=<sha> nomad/nginx-app.nomad.hcl
nomad job status nginx-app
```
Observed result (full output in [docs/nomad-evidence.txt](docs/nomad-evidence.txt)): job validated and planned, then run. The deployment completed as successful with 1 allocation running and 1 healthy, the Consul health check on /healthz was passing, and healthcheck.sh returned HTTP 200 against the dynamic port. Resources are 100 MHz and 64 MB as specified, with no deviation. Image tag is the commit SHA. Ran on a single dev agent inside a GitHub Codespace.

## Task 6 - Loki
See [monitoring/loki_setup.md](monitoring/loki_setup.md). Screenshot: **TODO** `![Grafana Explore](docs/screenshots/loki-explore.png)`

## Troubleshooting
1. **CI test job failed with "Permission denied" on healthcheck.sh.** The executable flag was lost when the files passed through Windows. Fixed with `git update-index --chmod=+x scripts/*.sh`, committed, and CI went green.
2. **Container would not start and curl showed a Jenkins page.** Port 8080 on my machine was already used by Jenkins, and healthcheck.sh reported OK against Jenkins instead of my app. Fixed by publishing on host port 8081 (`-p 8081:8080`).
3. **git push returned 403 denied to another user.** Windows had saved credentials for a different GitHub account. Fixed by removing the entry from Windows Credential Manager and signing in again as the repo owner.
4. **Promtail would have matched no containers.** The Docker `ancestor` filter does not accept wildcards. Fixed by keeping containers by name in relabel_configs.

## Known limitations
- Single Nomad node, no TLS, no ACLs.
- Grafana runs with anonymous admin; local use only.
- Promtail reads the Docker socket, which is highly privileged.
- Image tag `latest` is published but Nomad deploys by SHA.
- No metrics, alerting or log retention tuning.
