# gvm-feed-server
[https://github.com/dgiorgio/gvm-feed-server](https://github.com/dgiorgio/gvm-feed-server)

The `gvm-feed-server` is a Docker server that replicates the official OpenVAS Community Feed, published by Greenbone, to create a local rsync mirror for OpenVAS Community Edition installations.

> Greenbone renamed its free edition from Greenbone Community Edition (GVM) to OpenVAS Community Edition. This project keeps the `gvm-feed-server` name (repository, image and container) for compatibility.

#### Quick start
```console
$ docker run -d --name gvm-feed-server --restart always \
    -p 873:873 -v gvm-feed-data:/data \
    --log-opt max-size=10m --log-opt max-file=5 \
    dgiorgio/gvm-feed-server:latest
```
Point your OpenVAS installation's feed sync to `rsync://<server>/` instead of the Greenbone feed server.

#### Tags
- `latest`: latest build.
- `2.5`: latest build of version 2.5.
- `2.5-YYYYMMDD`: build of a specific date (never changes).

#### Run with docker compose
```console
$ git clone https://github.com/dgiorgio/gvm-feed-server
$ cd gvm-feed-server
$ docker compose up -d
```
By default, synchronization will start as soon as the container starts. A cron job is also set up to run automatically with the default schedule: `0 */1 * * *`

For more details on startup and synchronization scripts, see [docker-entrypoint.sh](https://github.com/dgiorgio/gvm-feed-server/blob/master/build/docker-entrypoint.sh)

#### Building the Docker Image
```console
$ cd gvm-feed-server
$ ./build.sh
```

#### Docker Compose Customization
##### Environment Variables
You can customize the synchronization using environment variables:

- **CRON**: cron schedule for the synchronization (default: `0 */1 * * *`; example: `*/30 * * * *` to run every 30 minutes).
- **SERVERS**: feeds to synchronize, separated by spaces (default: `data-objects nvt-feed scap-data cert-data community-legacy community`).
- **RSYNC_COMMAND**: rsync command used for each feed; `${SERVER}` is replaced by the feed name. In `docker-compose.yml`, write it as `$${SERVER}` so Docker Compose does not expand it. Default:
  ```
  rsync -rltpv --delete-delay --delay-updates --temp-dir=/data/.tmp --timeout=600 --exclude private/ rsync://feed.community.greenbone.net:/${SERVER} /data/${SERVER}
  ```
  Up to version 2.4 this variable was ignored. If you set it, check that it contains `$${SERVER}`; otherwise the sync stops with an error.

Only one synchronization runs at a time: if a cron run starts while another one is still running, it is skipped. The Greenbone feed server temporarily blocks IPs that run concurrent syncs.

On the first start (empty volume), the rsync server only starts after a complete synchronization, so clients never receive incomplete feeds. After that, the rsync server starts immediately and synchronization runs in the background; `--delay-updates` makes updated files appear only at the end of each feed's sync.

##### Example of docker-compose.yml with Customization
```yaml
---

services:
  app:
    image: "dgiorgio/gvm-feed-server:latest"
    hostname: "gvm-feed-server"
    restart: always
    ports:
      - "873:873"
    volumes:
      - "data:/data"
      - "/etc/localtime:/etc/localtime:ro"
    environment:
      - CRON=*/30 * * * *
    logging:
      driver: "json-file"
      options:
        max-size: "10m"
        max-file: "5"

volumes:
  data:

```

#### Logs
Synchronization and rsync server logs are written to the container output:
```console
$ docker compose logs -f
```
Since version 2.5, logs are no longer written to `/var/log/*.log`; the `log` volume used by older `docker-compose.yml` files can be removed.

#### Test repository
To test the rsync server, replace `gvm_feed_server.service.com` with your server’s address:
```console
rsync --list-only rsync://gvm_feed_server.service.com:/
```

## License
This Docker image is licensed under the MIT, see [LICENSE](LICENSE).
