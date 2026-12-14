# Loki log aggregation setup

## Start the stack
```sh
cd monitoring
docker compose up -d
docker compose ps
```
Grafana: http://localhost:3000 (anonymous admin, local use only). Add a Loki data source with URL `http://loki:3100`.

## Label set
| Label | Source |
|---|---|
| `job` | static, `nginx-app` |
| `container` | Docker container name |
| `service` | Nomad job name label (`com.hashicorp.nomad.job_name`) |
| `nomad_alloc_id` | Nomad allocation ID label |

Promtail discovers containers through the Docker socket and keeps only containers whose image matches `ghcr.io/*/devops-intern-final*`.

## Generate traffic
```sh
PORT=<dynamic port from `nomad job status nginx-app`>
curl -s localhost:$PORT/ >/dev/null
curl -s localhost:$PORT/does-not-exist >/dev/null   # 404
```

## LogQL queries
```logql
{job="nginx-app"}
{job="nginx-app"} |= "GET" != "\" 200 "
{job="nginx-app"} |~ "\" 404 "
```
Results: **TODO - paste what you observed and add the Grafana Explore screenshot as `docs/screenshots/loki-explore.png`.**

## Problems and fixes
**TODO - record the real problems you hit here.** Common ones: Promtail cannot read `/var/run/docker.sock` (permissions), no containers matched because the image filter did not match your username, Loki rejecting old timestamps.
