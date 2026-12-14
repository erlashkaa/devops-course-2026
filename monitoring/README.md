# Practical work 14: Monitoring

Docker Compose stack with Prometheus, Grafana, Node Exporter, cAdvisor and a
controlled-load container. All web interfaces are bound to `127.0.0.1` on the
Ubuntu VM and are accessed from the host through an SSH tunnel.

Prometheus scrapes targets every 15 seconds and keeps up to seven days or 1 GB
of time-series data. Grafana and Prometheus use named volumes.

Start the stack on the VM:

```bash
docker compose up -d
docker compose ps
```

Open the tunnel from Windows:

```powershell
ssh -N -i "$env:USERPROFILE\.ssh\devops_vm_pr5" -p 2222 `
  -L 3000:127.0.0.1:3000 -L 9090:127.0.0.1:9090 `
  -L 9100:127.0.0.1:9100 -L 8080:127.0.0.1:8080 `
  devops@127.0.0.1
```

The `load_test.py` script allocates 64 MiB and uses CPU for 120 seconds. The
`monitoring-demo` container has no network and is limited to 0.5 CPU and
128 MiB of memory.
