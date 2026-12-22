# Linux final project — Docker and NGINX load balancing

A separate Ubuntu Server lab demonstrating containerized web backends behind an NGINX gateway. Docker Compose defines three NGINX containers, loopback-only backend ports and health checks. The host gateway distributes traffic and handles public lab access.

## Coursework tasks (paraphrased from project documentation)
- Provision an independent Ubuntu VM and install Docker and NGINX.
- Deploy multiple containerized web servers with shared static project content.
- Configure load balancing, protected backend exposure, HTTPS and restricted administrative access.
- Demonstrate backend failure and recovery, verify service access, and document the lab setup.

## Run the backend lab
```bash
cd project-source
docker compose up -d
docker compose ps
curl http://127.0.0.1:8081/portfolio/
````

The gateway configuration is a template for the original isolated lab. Adapt addresses, domain names and TLS paths; create your own certificates. Use the verification script only after adapting its assumptions to the VM and lab setup. The original manual contains environment-specific examples.

VM disks, original credentials, certificate secrets, personal screenshots and logs were deliberately excluded. This snapshot is not evidence of a new successful deployment on another host.

The original Linux final-project guide required selecting **one** project option, including three functional websites, local HTTPS, protected SSH access, explanations and genuine test evidence. Both lab implementations are archived here as skills demonstrations; this does not claim that both counted toward exam credit.
