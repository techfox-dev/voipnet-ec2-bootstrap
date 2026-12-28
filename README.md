# Voipnet EC2 Bootstrap

Bootstrap a Debian 13 EC2 instance for the private Voipnet Online Messaging API repository.

The script installs Docker Engine and Compose from Docker's signed Debian apt repository, installs GitHub CLI and SSH tools, asks you to authorize GitHub CLI in a browser, creates an SSH key on the instance, adds it as a read-only deploy key to the API repository, and clones or fast-forwards that repository under `/opt`.

The GitHub CLI login is temporary and removed when the script exits. The SSH private key stays on the EC2 instance. GitHub grants that deploy key access to this repository only.

Review the script before running it. From an EC2 shell with `curl` available:

```sh
curl -fsSLO https://raw.githubusercontent.com/techfox-dev/voipnet-ec2-bootstrap/main/init.sh
less init.sh
bash init.sh
```

Run as your normal Debian user with `sudo` access. When the script finishes:

```sh
cd /opt/voipnet-online-messaging-api
cp .env.example .env
```

Fill in `.env`, then run `./init.sh` to build and start the API container. The private repo script uses `sudo docker compose` and follows container logs.

If GitHub returns HTTP 422 while adding the deploy key, check whether the organization allows deploy keys under **Settings > Member privileges > Deploy keys**. The key created by this script is read-only and scoped to the API repository. A 422 can also mean the key is already attached to another repository.
