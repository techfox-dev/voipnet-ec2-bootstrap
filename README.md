# Voipnet EC2 Bootstrap

Bootstrap a Debian 13 EC2 instance for the private Voipnet Online Messaging API repository.

The script installs Docker Engine and Compose from Docker's signed Debian apt repository, installs Git and SSH tools, and prepares `/opt/voipnet-online-messaging-api` as a directory owned by the current user. It does not log into GitHub, create SSH keys, or clone repositories.

Review the script before running it. From an EC2 shell with `curl` available:

```sh
curl -fsSLO https://raw.githubusercontent.com/techfox-dev/voipnet-ec2-bootstrap/main/init.sh
less init.sh
bash init.sh
```

Run as your normal Debian user with `sudo` access. After bootstrap, clone the private repository with your existing SSH access:

```sh
git clone git@github.com:techfox-dev/voipnet-online-messaging-api.git /opt/voipnet-online-messaging-api
cd /opt/voipnet-online-messaging-api
cp .env.example .env
```

Fill in `.env`, then run `./init.sh` to build and start the API container. The private repo script uses `sudo docker compose` and follows container logs.
