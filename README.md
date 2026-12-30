# jellyfin_docker

[Jellyfin](https://jellyfin.org) media server in Docker, using the official image and your `~/media` folder.

| Path | Purpose |
|---|---|
| `scripts/install.sh` | Sets up and starts everything |
| `.env.example` | All settings, copied to `.env` on first run |
| `docker-compose.yml` | The Jellyfin service |
| `docker-compose.nvidia.yml` | NVIDIA GPU access, added when a GPU is found |

## Setup

Requires Linux and Docker with the Compose plugin. For GPU transcoding, also install the NVIDIA driver and [nvidia-container-toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html).

```bash
git clone https://github.com/b0xer/jellyfin_docker.git
cd jellyfin_docker
./scripts/install.sh        # --cpu to skip the GPU
```

Then open `http://<server-ip>:8096`:

1. **Create the admin account right away.** Until you do, anyone on your network can.
2. Add libraries: Movies → `/media/movies`, Shows → `/media/shows`.
3. With a GPU, go to **Dashboard → Playback → Transcoding**:
   - Hardware acceleration: **NVIDIA NVENC**
   - Hardware decoding: tick the codecs your GPU supports ([NVIDIA's list](https://developer.nvidia.com/video-encode-decode-support-matrix))
   - Turn on **Enable hardware encoding**. Leave AV1 encoding off unless your GPU supports it.

The media folder is writable: **deleting an item in Jellyfin deletes the real file.**

## Settings

Edit `.env`, then run `./scripts/install.sh` again. With several GPUs, set `NVIDIA_GPU` to the one to use.

Jellyfin is open to your LAN over plain HTTP. Don't forward the port to the internet; use a VPN or an HTTPS reverse proxy.

## Update

Back up first, set `JELLYFIN_VERSION` in `.env` to a [newer release](https://github.com/jellyfin/jellyfin/releases), then run `./scripts/install.sh`. To go back to an older version, restore the backup too.

## Backup and restore

Covers settings, users and library data, but not your media.

```bash
# Back up
docker compose stop
docker compose run --rm -T --no-deps --entrypoint tar jellyfin -C /config -cz . > jellyfin-backup.tar.gz
docker compose start
```

```bash
# Restore: replaces the current settings
docker compose stop
docker compose run --rm -T --no-deps --entrypoint sh jellyfin -c 'find /config -mindepth 1 -delete && tar -C /config -xz' < jellyfin-backup.tar.gz
docker compose start
```

## Everyday commands

```bash
docker compose logs -f      # logs
docker compose down         # stop; settings are kept
docker compose down -v      # stop and erase settings and cache (not media)
```
