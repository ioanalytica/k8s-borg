# Changelog

## 1.6.2

Borg UI 2.4.16 fixes seven security issues, which are public now: upgrade soon,
above all if people other than admins use your Borg UI, and update agents
outside the cluster too.

* **Borg UI 2.4.16 and a new agent.** The `borg-ui` submodule moves from
  v2.4.15 to karanhudia/borg-ui's v2.4.16 release. The UI image is `2.4.16`.
  The agent becomes 0.1.30: the chart's own agents get it with the upgrade,
  other enrolled agents are offered it.
* **Security fixes in Borg UI:**
  * **GHSA-rmg8-fc7j-cf38:** a login with the default password `admin123` can
    only replace that password. Before, only the web UI insisted on it, the
    API did not.
  * **GHSA-8ff4-2fxh-7j4f:** an SSH repository address that `ssh` could read
    as an option is refused, on the server and on agents from 0.1.30 on.
  * **GHSA-76cj-qm7w-c5gx:** the destination of an operator's restore is
    checked again when the restore starts, so swapping the folder for a link
    no longer leads it out of the mount points.
  * **GHSA-r2pv-8wvw-6v8q:** only admins can read archives that hold Borg UI's
    own data, because its secret key is in them.
  * **GHSA-7r5m-955m-gpm4:** Borg UI's data directory stays off limits to
    non-admins when a second mount also leads to it.
  * **GHSA-5xgq-v522-rg37:** downloads and live updates use a 60-second token
    in their address instead of the login token, and each user has a limited
    number of live streams.
  * **GHSA-39j5-h5j8-46mr:** error details of restoring Borg UI itself are
    shown to admins only.
* **Upgrade notes:**
  * **A new install with `admin123` as its configured admin password stops.**
    The reconcile Job says so and names the way out: configure another
    `borgUI.adminPassword` and upgrade the release, and the next run sets it
    in Borg UI. An install whose first-login password step is done keeps
    working; if its admin still has `admin123`, change that in Borg UI, then
    configure the new password.
  * **A placeholder such as `{hostname}` in the user or host part of an SSH
    repository address is refused.** Write the real name into
    `borg.repoBase`. Placeholders in the path and in archive names stay
    allowed.
  * **A login token in an address (`?token=`)** still works and logs a
    warning. Scripts send it in the `X-Borg-Authorization` header, or ask
    `POST /api/auth/url-token` for a short-lived one.
  * **Operators and viewers can no longer browse or restore from a repository
    that holds a "This machine" backup.** The chart turns "This machine" off.
* **Two database migrations**, applied on startup: the Alembic head moves from
  a7c9e1f3b5d2 to e1b7c3a9d5f4. They store the type `ssh` on server-side SSH
  repositories that were saved as `local`, and add the mark for repositories
  that hold Borg UI's own data. Borg UI refuses to start on a database a newer
  release has migrated: going back to 1.6.1 needs the database backup from
  before the upgrade.
* **Also new in Borg UI since 2.4.15:**
  * **Cancelling a Borg 1 job over SSH** no longer leaves its `ssh` and the
    repository lock behind (karanhudia/borg-ui#1809), and neither does a mount
    that times out (karanhudia/borg-ui#1802).
  * **Borg UI keeps answering while it tidies its history** after a prune
    (karanhudia/borg-ui#1792).
  * **Backup reports and stale backup alerts** no longer show the user name or
    password in a repository address (karanhudia/borg-ui#1781).
  * **A plan's restore check on an agent repository** waits for a running
    archive listing instead of failing (karanhudia/borg-ui#1788).
  * **rclone:** a sync no longer replaces a cloud copy with another repository
    or with a folder that holds none (karanhudia/borg-ui#1806), and the server
    can restore from an rclone repository (karanhudia/borg-ui#1801).
  * **Repositories on SSH** can be restored to an SSH destination
    (karanhudia/borg-ui#1800).
  * **MQTT** connects when the broker starts after Borg UI
    (karanhudia/borg-ui#1797).
* **The FUSE notes name restores to an SSH destination.** They mount through
  sshfs, so they fail with `borgUI.fuse.enabled: false`, as before; the chart's
  comments had left them out.

## 1.6.1

* **Borg UI 2.4.15.** The pin stays (agent 0.1.29, no database change).
* **Alpine package fixes in the agent image.** The image is built anew and
  upgrades its base image's packages: sqlite-libs moves from 3.54.1-r1 to
  3.54.1-r2, which fixes CVE-2026-154739 and CVE-2026-154740, both HIGH, and
  musl from 1.2.6-r7 to 1.2.6-r9. Upgrading is recommended.

## 1.6.0

* **Borg UI 2.4.15.** The pin stays (agent 0.1.29, no database change).
* **Restore checks from the values.** `borg.restoreCheck` sets the schedule of
  Borg UI's restore check and the paths it restores, for all agent pods
  (`default`) or per pod hostname (`perHost`), as `borg.checkSchedule` does for
  `borg check`. The new `set-restore-check-schedule` applies it when an agent
  pod starts. Nothing is configured by default, and a restore check set by hand
  in Borg UI stays in a release that configures none. See
  [Restore checks](https://k8s-borg.ioanalytica.com/features/borg-ui-agents#restore-checks).

## 1.5.1

* **Borg UI 2.4.15 and a new agent.** The `borg-ui` submodule moves from
  ecfeb3ff8 to karanhudia/borg-ui's v2.4.15 release. The UI image is `2.4.15`.
  The agent becomes 0.1.29: the chart's own agents get it with the upgrade,
  other enrolled agents are offered it. No database migration. New since
  1.5.0:
  * **A restore check of chosen paths on an agent repository compares the
    restored files with the archive** (karanhudia/borg-ui#1773), by size and
    SHA-256, as the check on the server already does. Before, it only made
    sure that the paths could be extracted. An agent older than 0.1.29 keeps
    doing that, and the check's log says so. The comparison reads the chosen
    paths from the repository a second time.
  * **A dialog asks about usage analytics** after login, unless the user has
    answered before or has turned analytics off (karanhudia/borg-ui#1730). The
    web UI sends no page view or usage event before "Allow analytics". Error
    reports and the usage events of the MCP server (tool names and outcomes)
    do not wait for the answer: they are sent until it is "No thanks". The
    answer can be changed in Settings > Preferences.
  * **Enter verifies the two-factor code** at login (karanhudia/borg-ui#1784).
  * **HTML notification mails** show names, paths and messages with characters
    such as `<` and `&` as they are (karanhudia/borg-ui#1778).
  * **A Borg 2 restore on the server counts its files**, so one that ends with
    a warning after writing every file is no longer reported as failed
    (karanhudia/borg-ui#1772).
  * **Borgmatic export and import** keep a disabled prune disabled, and import
    both of two repositories with the same directory name
    (karanhudia/borg-ui#1775, #1776).

## 1.5.0

Two groups of chart values are gone, and a wrong key name in a `secretRef` now
stops the pod: read the entries below before the upgrade.

* **Borg UI stays on the pin of 1.4.4** (`2.4.14-9-gecfeb3ff8`). The agent is
  unchanged and stays 0.1.28.9; enrolled agents are offered no upgrade. No
  database migration.
* **The `alpine/kubectl` image is gone.** The init container
  `resolve-db-credentials`, which reads the Secrets of `secretRef` database
  instances, runs the agent image and asks the Kubernetes API itself, with the
  same ServiceAccount and the same get-only Roles. One image less to pull, and
  none of its open CVEs. `databases.credentialsResolver` is removed; a value
  still set there has no effect.
* **The internal cache is Valkey 9 and has no volume.** With
  `borgUI.redis.mode: internal` the release runs `valkey/valkey:9-alpine`
  instead of `redis:7.4-alpine`, whose published image lags behind Alpine's
  package fixes. It is a cache in memory and re-fills after a restart:
  `borgUI.redis.internal.persistence` is removed, and a value still set there
  has no effect. **The upgrade deletes the claim `<fullname>-redis-data`** that
  `persistence.enabled: true` had created; an `existingClaim` is left alone
  and can be deleted by hand. `mode: external` is unchanged.
* **A `usernameKey` or `passwordKey` the Secret does not have stops the pod.**
  For MariaDB, MySQL, PostgreSQL, Redis and Valkey the resolver took a key
  that does not exist for an empty user or password, and the dump failed later
  or ran without a login. Now `resolve-db-credentials` fails and its log names
  the instance, the Secret and the key, as for a Secret that does not exist.
  **Check the key names before the upgrade**: with a wrong one the cluster
  backup and the console pod no longer start. A key that exists with an empty
  value is still taken as it is.

## 1.4.4

* **Borg UI pinned nine commits past 2.4.14.** The `borg-ui` submodule moves
  from the v2.4.14 release to karanhudia/borg-ui's main (ecfeb3ff8), which the
  ioanalytica/borg-ui fork's main matches; upstream has not released it yet.
  The UI image is `2.4.14-9-gecfeb3ff8`. The agent becomes 0.1.28.9: its
  urllib3 moves to 2.8.1, so enrolled agents are offered the upgrade. No
  database migration.
  * **urllib3 2.8.1 in the agent**, a security release (CVE-2026-141412,
    CVE-2026-141413, CVE-2026-141414, CVE-2026-141415).
  * **A backup runs its Borg through the shared job process**
    (karanhudia/borg-ui#1758), as check, compact and prune already do. A
    Borg output line over 64 KiB no longer stops the reading, which left Borg
    hanging on a full pipe until the backup was cancelled.
  * **A Borg 2 archive delete runs through the shared job process**
    (karanhudia/borg-ui#1757). A cancel that reaches the delete once Borg has
    done its work no longer goes on to start the compact; the one-hour limit
    on both commands is gone.
  * **A restore keeps a bounded part of Borg's output**
    (karanhudia/borg-ui#1762): the first and last 1000 lines of each stream
    in its log, built in a worker thread. A restore that prints a line per
    file grew the server's memory without a limit and blocked its requests,
    up to the server being killed for memory.
  * **A repository's pre-backup hook runs before its path is checked**
    (karanhudia/borg-ui#1763), so the hook can mount a removable drive or a
    share that holds the repository.
  * Backend dependency updates, among them croniter 8.0.0, FastAPI 0.168.3
    and uvicorn 0.58.0, and frontend updates.
* **The Borg UI images are built on the current Debian 13 packages**, with
  sudo 1.9.16p2-3+deb13u8 (CVE-2026-150135).
* **The agent's MySQL client from the image of 2026-12-22.** The official
  `mysql:8.4.13` image was built anew once more on 2026-12-22. The client
  stays 8.4.13.1 on Oracle Linux 9.9, and OpenSSL 3.5.10-1, libstdc++ and
  libgcc 11.5.0-17 stay as they were; glibc, which the agent image takes
  along with it, moves to the errata build 2.34-290.0.1.el9_9.3
  (2.34-290.0.1.el9_9 before).

## 1.4.3

* **Borg UI 2.4.14**, a security release. The `borg-ui` submodule moves from
  v2.4.13 to karanhudia/borg-ui's v2.4.14 release. The UI image is `2.4.14`.
  The agent is unchanged and stays 0.1.28; enrolled agents are offered no
  upgrade. New since 1.4.2:
  * **Security fixes** (GHSA-2mcq-c44x-83c2, GHSA-8gwc-cvv6-gghw,
    GHSA-2hqc-jv89-6jvh). Access tokens belong to a login session on the
    server that a logout or a password change ends; OIDC sign-ins are bound to
    the browser that started them, and linking an identity asks for
    confirmation; credentials of agent jobs and password parameters of older
    scripts are stored encrypted, and finished agent jobs drop theirs.
  * **Restore checks** cover every repository, show where each check ran,
    compare the restored probe paths with the archive and export a
    verification report as CSV (karanhudia/borg-ui#1742, #1749, #1752,
    #1754).
  * **Personal notifications**: each user can set up notification services of
    their own, with stale-backup alerts and reports (karanhudia/borg-ui#1743,
    #1745).
  * **No more canary warning on agent repositories** after a restore check
    (karanhudia/borg-ui#1748).
  * Check, compact and prune (Borg 1 and 2) and Borg 1 archive delete run
    through one shared job process (karanhudia/borg-ui#1746, #1756); no
    change in what they do.
* **Three database migrations**, applied on startup: the Alembic head moves
  from e3a9c4f1b7d2 to a7c9e1f3b5d2. They add the login sessions and the OIDC
  flow binding, and encrypt the stored agent-job and script credentials in
  place. Borg UI refuses to start on a database a newer release has migrated:
  going back to 1.4.2 needs the database backup from before the upgrade. The
  encryption uses Borg UI's secret key in its data volume, so keep that
  volume (or the key) together with the database. Older database backups and
  exports still hold those credentials in plain text.
* **Upgrade notes:**
  * **Users sign in again** once their current token expires: a token
    issued before the upgrade keeps working until then but cannot be
    refreshed. A login now ends seven days after sign-in however often it is
    refreshed; `SESSION_MAX_LIFETIME_MINUTES` in `borgUI.extraEnv` changes
    that. The admin PAT the chart's reconcile job keeps is not affected.
  * **`TRUSTED_PROXIES` now takes effect**; Borg UI ignored it before. Left
    unset (`127.0.0.1,::1`), Borg UI takes no forwarded header from the
    ingress controller, as before. An install that turned off Borg UI's own
    login (`DISABLE_AUTHENTICATION` in `borgUI.extraEnv`) and lets the proxy
    in front send the user header must now list that proxy's pod addresses
    (for example the pod network's CIDR) in `TRUSTED_PROXIES`, or every
    request is refused with 401; the log line "Proxy identity headers refused
    from an untrusted peer" names the address that connected.
  * **`FORWARDED_ALLOW_IPS` is no longer read.** Set `TRUSTED_PROXIES`
    instead. The chart always sets `PUBLIC_BASE_URL` from
    `borgUI.publicBaseUrl`, so the addresses Borg UI builds keep their scheme.
  * An OIDC sign-in that was under way during the upgrade has to start over.
* **PyYAML 6.0.5 in the agent image.** `mongodb-admin`, the helper of the MongoDB backup, reads its credentials file with PyYAML, which moves from 6.0.4 to 6.0.5.

## 1.4.2

* **Borg UI 2.4.13.** The `borg-ui` submodule moves from the fork's
  `io/integration-1.4.1` to karanhudia/borg-ui's v2.4.13 release (agent
  0.1.28). The six pull requests 1.4.1 carried on top of upstream (#1704,
  #1710, #1713, #1714, #1715 and #1716 there) are all in it, so no change of
  the fork's own is left. The UI image is `2.4.13`. The agent's code is
  unchanged but for its version, its pinned `idna` moves to 3.22, and
  enrolled agents are offered the upgrade. New since 1.4.1, among them:
  * **Plans on one repository wait for each other** (karanhudia/borg-ui#1720).
    The second of two plans scheduled on one repository at the same time was
    refused and failed; it now waits its turn.
  * **Cancelled jobs end what they started** (karanhudia/borg-ui#1725, #1726):
    a cancel during the pre-backup hooks ends the hook script, and a Borg 1
    archive delete reads cancelled only once its Borg is gone.
  * **A backup cancelled just as Borg finished keeps its result**
    (karanhudia/borg-ui#1734). It read cancelled while its archive was in the
    repository; it now reads completed.
  * **Queued and running operations can be cancelled in the UI**
    (karanhudia/borg-ui#1739), in the repository dialog under background work
    and, for queued ones, in the activity list.
  * **Borg 2's warning exit codes** on prune and archive delete count as
    completed with warnings, no longer as a failure (karanhudia/borg-ui#1723,
    #1724).
  * **A failed pre-backup script fails the backup** also when a later script
    is marked to skip it (karanhudia/borg-ui#1735). Such a backup read
    skipped before, and no failure notification went out.
  * **Restore checks in the scheduled backup report**
    (karanhudia/borg-ui#1741), on by default, with a switch of its own in
    Monitoring & Reports.
  * **Agents are listed by the name they were enrolled with**
    (karanhudia/borg-ui#1738), with the hostname beside it.
  * **The agent installer supports Fedora and RHEL-like systems**
    (karanhudia/borg-ui#1740).
  * **`BORG_UI_INSTANCE_ID`** pins Borg UI's licence instance id to a UUID
    (karanhudia/borg-ui#1733), so a new database keeps its licence seat. Set
    it with `borgUI.extraEnv`.
  * Backend dependency updates, among them FastAPI 0.167.0, uvicorn 0.56.0
    and Apprise 2.4.0.
* **Two database migrations**, applied on startup: the Alembic head moves from
  d4f7b2a9c6e1 to e3a9c4f1b7d2. They add the report switch and the columns for
  personal notification services (karanhudia/borg-ui#1736), which are off by
  default and have no UI yet. Borg UI refuses to start on a database a newer
  release has migrated: going back to 1.4.1 needs the database backup from
  before the upgrade.
* **etcd 3.7.5 in the agent image.** `etcdctl` and `etcdutl`, which the node backup uses for the datastore snapshot, move from 3.7.4 to 3.7.5.
* **s3fs 1.98 in the agent image**, built from the release, moved from 1.97.
  1.98 carries the listing fix the image added to 1.97 as a patch (s3fs-fuse
  #2929), so the patch is gone. It signs with SigV4 only, no longer follows
  redirects to other hosts, and asks the server for fewer object headers
  while it lists a directory. It also ends itself when the server refuses a
  bucket for good, such as a missing one; `s3-mount-bucket` now counts a
  mount only while its s3fs still runs after the first listing, so such a
  bucket is skipped as before and not archived as an
  empty directory.
* **pymongo 4.20.3 in the agent image.** `mongodb-admin`, the helper of the MongoDB backup, moves from pymongo 4.20.2 to 4.20.3.
* **The agent's MySQL client from the image of 2026-12-14.** The official
  `mysql:8.4.13` image was built anew once more on 2026-12-14. The client
  stays 8.4.13.1 on Oracle Linux 9.9, and glibc 2.34-290, libstdc++ and
  libgcc 11.5.0-17 stay as they were; OpenSSL, which the agent image takes
  along with it, moves from 3.5.9-1 to 3.5.10-1.

### Project and CI

* **A release's signing tries a refused signature again.** The sign job gave
  cosign all four artifacts in one call, and cosign gives up on Sigstore's
  transparency log within seconds; one refused entry failed the job. On the
  day of 1.4.1 the log refused about a third of the entries, and the release
  candidate and the release each took six runs of the job. Each artifact is
  now signed in a call of its own, up to six times with a pause between them,
  before the job fails.

## 1.4.1

* **Borg UI pinned six commits past 1.4.0's pin.** The `borg-ui` submodule
  moves from `io/integration-1.4.0` to `io/integration-1.4.1` on the
  ioanalytica/borg-ui fork: the same upstream commit and the same three pull
  requests as in 1.4.0, plus three more that are approved but not merged
  upstream yet. The UI image is `2.4.12-17-g02ba9b9a7`; the agent stays
  0.1.27, its code is unchanged. No database migration.
  * **rclone 1.76.1 in the Borg UI images** (karanhudia/borg-ui#1710), a
    security release built with Go 1.27.5; the agent image has had it since
    1.4.0. The runtime base is built anew with it. Upgrading is recommended.
  * **A database password that needs quoting in a URL no longer stops the
    start** (karanhudia/borg-ui#1715). With PostgreSQL and a `@`, `:`, `/`,
    `%` or `+` in the password or the user name, the database upgrade at
    startup failed with "invalid interpolation syntax".
  * **"This machine" can back up and restore Borg UI's state on PostgreSQL**
    (karanhudia/borg-ui#1716). The chart keeps "This machine" turned off, so
    an install sees no change.
* **A Borg 2 repository over rclone can no longer carry connection-string
  parameters in its URL.** rclone 1.76.1 refuses to serve such a remote, so
  Borg 2 fails on `rclone:remote,option=value:path` with "serving remotes
  with connection string parameters is not allowed". The agent image has had
  rclone 1.76.1 since 1.4.0, the Borg UI images have it from this release.
  Neither the chart nor Borg UI writes such a URL; a repository URL entered
  by hand can have one. Move the options into the remote's configuration
  (`option = value` in `rclone.conf`, or `RCLONE_CONFIG_<REMOTE>_<OPTION>`)
  and use `rclone:remote:path`. Borg takes the changed URL for a relocated
  repository and asks once to confirm it; `BORG_RELOCATED_REPO_ACCESS_IS_OK=yes`
  answers where nobody can. A configured remote without parameters and an
  on-the-fly remote such as `rclone::local:/path` work as before.

## 1.4.0

1.4.0 was prepared as 1.3.17 (prerelease 1.3.17-rc.1). It became a minor
release because the chart now turns Borg UI's "This machine" off; 1.3.17 is
not released.

* **Borg UI's "This machine" is turned off** (karanhudia/borg-ui#1714). It
  backs up the host Borg UI runs on, and the server pod mounts no host root,
  so the chart always sets `THIS_MACHINE_ENABLED=false`: no dashboard card,
  no first-start welcome and no recovery kit; an empty install opens Quick
  Start. A "This machine" plan set up under 1.3.17-rc.1 stays an ordinary
  plan and keeps running; delete it in the UI if it is not wanted.
* **Borg UI 2.4.12.** The `borg-ui` submodule moves from the v2.4.11 release
  to the v2.4.12 release, 82 commits later (agent 0.1.27). Among them:
  * **Universal search** (karanhudia/borg-ui#1692, #1693, #1695, #1699): a
    search page and a header box find a file name across every repository's
    archives, with the file's history, and small text files can be viewed
    and compared between archives. The search index is filled by a
    background task after the start, not by the upgrade; on PostgreSQL it
    uses the `pg_trgm` extension where the database allows it, and without
    it search falls back to a slower scan.
  * **Restore hooks and plan scripts on the source host**: repositories get
    pre-restore and post-restore hooks (karanhudia/borg-ui#1625), and a
    plan's scripts can run on the host the backup reads
    (karanhudia/borg-ui#1611).
  * **"This machine"** gains a dashboard card, a recovery kit and a restore
    of Borg UI from its own backups (karanhudia/borg-ui#1614, #1622, #1630).
    The chart turns it off, see above.
  * **MCP and MQTT are out of beta** (karanhudia/borg-ui#1703, #1705). An
    installation that had MQTT switched on with its beta switch off is
    switched off by the upgrade instead of starting to publish.
  * **Agent work through a server restart and cancels**: restores, restore
    checks and post-backup and post-restore hooks on an agent go on through
    a server restart, and cancelled or interrupted agent jobs end with the
    right result (karanhudia/borg-ui#1650, #1651, #1655, #1671, #1684,
    #1696, among others).
  * **SSH to Windows hosts**: keys deploy to Windows OpenSSH hosts, and a
    Windows PC preset sets them up (karanhudia/borg-ui#1687, #1689).
  * Backend dependency updates, among them cryptography 51.0.1, FastAPI
    0.165.1, SQLAlchemy 2.1.10 and uvicorn 0.55.0.
* **Pinned past v2.4.12, for 1.4.0-rc.1.** The `borg-ui` submodule points at
  `io/integration-1.4.0` on the ioanalytica/borg-ui fork: v2.4.12, three
  later upstream commits (among them karanhudia/borg-ui#1711, a repository
  path under a read-only parent can be used when the directory already
  exists), and three pull requests that are approved but not merged upstream
  yet. The UI image is `2.4.12-11-gfb91f84c3`; the agent stays 0.1.27, its
  code is unchanged. 1.4.0 itself pins upstream again once the pull requests
  are merged.
  * **A pod is recognised as a container** (karanhudia/borg-ui#1713). Borg UI
    took a pod, which has no `/.dockerenv`, for a native install and its own
    filesystem for the host's.
  * **A remote backup stops the Borg on the source host when its ssh
    connection ends** (karanhudia/borg-ui#1704), for example on a cancel or
    a server restart, instead of leaving it running and holding the
    repository lock.
* **Eight database migrations**, applied on startup. The Alembic head moves
  from b4d8f2a6c1e9 to d4f7b2a9c6e1. On SQLite, the tables that had lost
  `AUTOINCREMENT` are rebuilt with it, so a new row can no longer take the
  id of a deleted one (`archive_changes`, the largest table, is left as it
  is). Borg UI refuses to start on a database a newer release has migrated:
  going back to 1.3.16 needs the database backup from before the upgrade.
* **Agent 0.1.27.** Agents on 0.1.26 or older are offered the upgrade; the
  chart's own agents get it with the new image.
* **Package fixes in the rebuilt images.** The Borg UI images upgrade glibc
  to 2.41-12+deb13u6 (CVE-2026-136270, HIGH), and the agent image, now on
  Alpine 3.25, has SQLite 3.54.1 (CVE-2026-119373, CVE-2026-119374 and
  CVE-2026-119379, HIGH). Upgrading is recommended.
* **rclone 1.76.1 in the agent image**, moved from 1.76.0. The Borg UI
  images keep 1.76.0 until Borg UI's runtime base moves to it
  (karanhudia/borg-ui#1710).
* **PostgreSQL is supported up to version 18.** PostgreSQL 19 is not
  supported, as a server or as the client; README and documentation say so.
  The image's base, `python:3.12-alpine`, moved to Alpine 3.25, where the
  unversioned `postgresql-client` is PostgreSQL 19; the image now installs
  `postgresql18-client` (18.7), as before. pg_dump 19's custom-format dumps
  of a slightly changed database deduplicated in Borg to about 60 % new
  data, against about 25 % with pg_dump 18.
* **The agent image is built on Alpine 3.25** (3.24 before), the base image
  `python:3.12-alpine` has moved to it.
* **The agent's MySQL client from the image of 2026-12-07.** The official
  `mysql:8.4.13` image was built anew once more on 2026-12-07. The client
  stays 8.4.13.1 on Oracle Linux 9.9, and glibc 2.34-290 and OpenSSL 3.5.9-1
  stay as they were; libstdc++ and libgcc, which the agent image takes along
  with it, move from 11.5.0-15 to 11.5.0-17.

### Project and CI

* **The daily CVE scan runs Trivy 0.77.0.** trivy-action's default was
  Trivy 0.70.0 of April; the version is pinned now, and Renovate keeps it
  current.

## 1.3.16

* **Borg UI 2.4.11.** The pin stays (agent 0.1.26, no database change).
* **Debian package fixes in the Borg UI images.** The runtime base is built
  anew and upgrades its Debian 13 packages: OpenSSL (openssl, libssl3t64 and
  openssl-provider-legacy) moves from 3.5.9-1~deb13u1 to 3.5.10-1~deb13u1,
  which fixes CVE-2026-107494 and CVE-2026-124709, both HIGH. Upgrading is
  recommended. The server image keeps its tag `2.4.11`, and
  `borgUI.image.pullPolicy` defaults to `IfNotPresent`: a node that already
  holds that image keeps the old one until it pulls the image again, for
  example with `borgUI.image.pullPolicy: Always` for the upgrade.
* **The agent's MySQL client from the image of 2026-12-02.** The official
  `mysql:8.4.13` image was built anew once more on 2026-12-02. The client
  stays 8.4.13.1 on Oracle Linux 9.9, and the libraries the agent image
  takes along with it are unchanged (glibc 2.34-290, OpenSSL 3.5.9-1,
  libstdc++ and libgcc 11.5.0-15): `mysql` and `mysqldump` are the same
  files as before.

## 1.3.15

* **Borg UI 2.4.11.** The pin stays (agent 0.1.26, no database change).
* **Alpine package fixes in the agent image.** The image is built anew
  and upgrades its base image's packages: OpenSSL (openssl, libssl3 and
  libcrypto3) moves from 3.5.9-r1 to 3.5.10-r0, which fixes
  CVE-2026-124709, HIGH. Upgrading is recommended.

### Project and CI

* **CVE-2026-97054 is off the accepted list.** The Trivy database now rates
  it MEDIUM, below the gate of the daily scan.

## 1.3.14

* **Borg UI 2.4.11.** The `borg-ui` submodule moves from the v2.4.10 release
  to the v2.4.11 release, 27 commits later (agent 0.1.26). Among them:
  * **Agent backups go on through a server restart**
    (karanhudia/borg-ui#1592). A backup, check, prune, compact or archive
    delete that a managed agent runs is no longer cancelled or marked failed
    when the Borg UI server restarts, for example when its pod is rescheduled
    or upgraded: the agent finishes it, and the new server process follows
    it up and records how it ended, plan runs included.
  * **Fewer stalls under load.** Requests that wait on Borg or on an agent
    no longer hold a database connection meanwhile, so many of them at once
    no longer exhaust the connection pool and block logins and other calls
    (karanhudia/borg-ui#1579, #1609).
  * **Scheduled backups.** The limit on scheduled backups counts every
    scheduled run, the scheduler decides on what the database holds when a
    run starts, and the first licensing lookup no longer races
    (karanhudia/borg-ui#1577, #1578, #1580). Agent jobs go only to an
    agent's current connection (karanhudia/borg-ui#1588).
  * **A dry-run prune on a Borg 1 agent repository works**; Borg 1 refuses
    `--stats` together with `--dry-run` (karanhudia/borg-ui#1593).
  * **Log retention keeps the logs the log save policy still shows**
    (karanhudia/borg-ui#1589).
  * **A plan created from a repository takes over its trigger mode and
    availability settings** (karanhudia/borg-ui#1594); availability checks
    can run up to every 365 days (karanhudia/borg-ui#1606).
  * **Clearer errors.** More Borg refusals that are fixed on the host (no
    Borg, a failed login, a path not in the archive, an untrusted
    certificate, a host that cannot be reached) answer with a status that
    names the cause instead of 500, and every response carries an
    `X-Request-ID` (karanhudia/borg-ui#1604).
  * **MCP manage tools** (beta, off by default): a manage connection can set
    up repositories, plans, schedules and more. A repository passphrase that
    Borg UI generates never passes through the AI; an admin reveals it once
    in the web UI (karanhudia/borg-ui#1585).
  * **"This machine"** (karanhudia/borg-ui#1587), a new plan that an admin
    sets up by hand to back up the host Borg UI runs on and Borg UI itself.
    In this chart that host is the server pod, not a node: the plan would
    back up the pod's own folders, hourly, into a repository on the Borg UI
    data volume. The chart's node and cluster backups are what protect the
    nodes; nothing is set up unless an admin does so.
  * SSH connection pickers show the SSH key's name, and tooltips open above
    their target.
* **Two database migrations**, applied on startup: `repositories` gains
  `passphrase_unsaved` (boolean, default false) and `backup_plans` and
  `repositories` gain `system_role` (empty by default, unique). The Alembic
  head moves from a9e3c7b1d5f2 to b4d8f2a6c1e9. Borg UI refuses to start on
  a database a newer release has migrated: going back to 1.3.13 needs the
  database backup from before the upgrade.
* **Agent 0.1.26.** Agents on 0.1.25 or older are offered the upgrade; the
  chart's own agents get it with the new image.
* **rclone 1.76.0 in the Borg UI images.** Borg UI's runtime base moves from
  rclone 1.75.2 to 1.76.0 (revision 4), the version the agent image has
  had since 1.3.5.

## 1.3.13

* **Borg UI 2.4.10.** The pin stays (agent 0.1.25, no database change).
* **Alpine valkey-cli fix in the agent image.** The agent image is built
  anew and upgrades its base image's packages: valkey-cli moves from
  9.0.7-r0 to 9.0.8-r0, which fixes a HIGH vulnerability (CVE-2026-130822).
  Upgrading is recommended.
* **pymongo 4.20.2 in the agent image.** `mongodb-admin`, the helper of the MongoDB backup, moves from pymongo 4.20.1 to 4.20.2.

## 1.3.12

* **Borg UI 2.4.10.** The pin stays (agent 0.1.25, no database change).
* **Debian zstd fix in the Borg UI images.** The runtime base and the
  server image built on it are built anew and upgrade their base image's
  packages: libzstd1 moves from 1.5.7+dfsg-1 to 1.5.7+dfsg-1+deb13u1, which
  fixes a HIGH vulnerability (CVE-2026-124851). The server image keeps its
  tag `2.4.10`, and `borgUI.image.pullPolicy` defaults to `IfNotPresent`: a
  node that already holds that image keeps the old one until it pulls the
  image again, for example with `borgUI.image.pullPolicy: Always` for the
  upgrade.
* **The cluster CronJob takes the console pod's backup schedule.** With
  `cluster.backupMode=cronjob` the CronJob ran on `cluster.schedule` only,
  every six hours by default, and an entry for `cluster.nodeName` under
  `borg.backupSchedule.perHost` was left unused, with a warning in the
  install notes, which Flux does not show. `cluster.schedule` is now empty
  by default: the CronJob then takes that `perHost` entry (`"off"`
  suspends the CronJob) and otherwise runs every six hours as before. A
  `cluster.schedule` that is set wins, and `borg.backupSchedule.default`
  does not apply to the CronJob. Only installs with such a `perHost` entry
  and no `cluster.schedule` change their cluster backup schedule.
* **The agent's MySQL client on Oracle Linux 9.9.** The official
  `mysql:8.4.13` image was built anew once more on 2026-11-23, now on
  Oracle Linux 9.9. The client stays 8.4.13.1; the libraries the agent
  image takes along with it move with that base: glibc from 2.34-275 to
  2.34-290, libstdc++ and libgcc from 11.5.0-14 to 11.5.0-15.

### Project and CI

* **Renovate writes the changelog line for components without checksums.**
  `.github/renovate.json` extends ioanalytica/renovate-config 1.2.0: when
  the version of the agent's MySQL client, pymongo, dnspython or PyYAML
  moves, the pin-checksums workflow adds its line under `## Unreleased`. A
  new MySQL image under the same version still gets its line by hand.

## 1.3.11

* **Borg UI 2.4.10.** The pin stays (agent 0.1.25, no database change).
* **MySQL client 8.4.13.1 in the agent image.** `mysql` and `mysqldump`,
  which back up and restore MySQL and Percona Server, are taken from the
  official `mysql:8.4.13` image. That image was built anew on 2026-11-23,
  and its client moves from 8.4.13 to 8.4.13.1.
* **PyYAML 6.0.4 in the agent image.** `mongodb-admin`, the helper of the
  MongoDB backup, reads its credentials file with PyYAML, which moves from
  6.0.3 to 6.0.4. The release bounds the expansion of nested merge keys,
  which could take exponential time.

## 1.3.10

* **Borg UI 2.4.10.** The pin stays (agent 0.1.25, no database change).
* **Debian krb5 fixes in the Borg UI images.** The runtime base and the
  server image built on it are built anew and upgrade their base image's
  packages: libgssapi-krb5-2, libk5crypto3, libkrb5-3 and libkrb5support0
  move from krb5 1.21.3-5+deb13u1 to 1.21.3-5+deb13u2, which fixes 14 HIGH
  vulnerabilities (CVE-2026-71199, CVE-2026-71200, CVE-2026-107364,
  CVE-2026-112315 to CVE-2026-112323, CVE-2026-118380 and CVE-2026-119079).
  The server image keeps its tag `2.4.10`, and `borgUI.image.pullPolicy`
  defaults to `IfNotPresent`: a node that already holds that image keeps
  the old one until it pulls the image again, for example with
  `borgUI.image.pullPolicy: Always` for the upgrade.
* **Every release upgrades the images' packages anew.** The release build
  runs the final stage of the agent image, which starts with `apk upgrade`,
  and the final stage of Borg UI's runtime base, which starts with
  `apt-get upgrade`, without the layer cache. A release no longer publishes
  the packages of an earlier one while the base image is unchanged; the
  server image is built on that runtime base. The end-to-end suites build
  the agent image the same way, so they test the packages Alpine serves at
  the time rather than those of an earlier run.
  The stages that compile Borg and s3fs or fetch etcd, rclone and the MySQL
  client keep their cache.

### Project and CI

* **Renovate runs every night, and what the images contain does not wait.**
  `.github/renovate.json` extends ioanalytica/renovate-config 1.1.1: update
  pull requests come every night instead of on Mondays, and an update of
  etcd, rclone, s3fs or the MySQL client comes in the night after its
  release instead of three days later. The Python packages of the agent
  image, the workflows and the tests keep the three days.

## 1.3.9

* **Borg UI 2.4.10.** The pin stays (agent 0.1.25, no database change).
* **Alpine package fixes in the agent image.** The image is built anew
  and upgrades its base image's packages: mariadb-client and mariadb-common
  move from 11.8.9 to 11.8.10, which fixes CVE-2026-101679, CVE-2026-101775
  and CVE-2026-101796, and libxml2 from 2.13.9-r2 to 2.13.9-r3, which fixes
  CVE-2026-86144, all HIGH.
* **etcd 3.7.4 in the agent image.** `etcdctl` and `etcdutl`, which the
  node backup uses for the datastore snapshot, move from 3.6.16 to 3.7.4.
  It is built with Go 1.26.11 and golang.org/x/net 0.62.0, which fix
  CVE-2026-97054 in Go's standard library and CVE-2026-78661 in x/net.
* **pymongo 4.20.1 in the agent image.** `mongodb-admin`, the helper of the
  MongoDB backup, moves from pymongo 4.19.0 to 4.20.1; the MongoDB servers it
  supports stay 4.4 and newer.

### Project and CI

* **Renovate on the shared preset, hash pins filled by a workflow.**
  `.github/renovate.json` extends the preset of ioanalytica/renovate-config.
  No update waits on the Dependency Dashboard any more: a new major, a new
  etcd minor, an s3fs release and a moved action tag come as pull requests
  with the label `decision`. There is no limit on open pull requests, each
  one requests a review, and security fixes come at any time. The MySQL
  client stays on the 8.4 LTS series. The sums of oras, etcd, rclone and s3fs
  are listed in `.github/checksums.yaml`: on the bot's branch,
  `.github/workflows/pin-checksums.yml` fills them from the release, after
  checking its PGP signature where one is given, and adds the CHANGELOG line
  of etcd, rclone and s3fs. "Dependency updates" in `CONTRIBUTING.md`
  describes it; `tests/renovate-config.bats` keeps every hash pin in the
  table.

* **PostgreSQL 18 in the local test stack and the k3d example.** Both move
  from 17 to 18, the newest server the database suite tests. A local stack
  from before needs `./stack.sh reset` once.

## 1.3.8

* **Borg UI 2.4.10.** The `borg-ui` submodule moves from Borg UI's `main` at
  3e2f4f6b to the v2.4.10 release, seventeen commits later (agent 0.1.25; two
  database migrations, applied on startup). Among them:
  * **MCP is a beta, off by default** (karanhudia/borg-ui#1582). After the
    upgrade, MCP tool calls and new MCP connections are refused until an
    admin turns the beta on under Settings > Advanced; existing connections
    can still be listed and revoked. With the beta on, operate connections
    can also start, cancel and retry jobs, run checks and restore files.
  * **A plan can prune only its own archives** (karanhudia/borg-ui#1564), an
    opt-in option for plans that share a repository. On an agent repository
    it needs agent 0.1.25 or newer; with an older agent the prune fails
    rather than pruning every archive. The plans the chart registers do not
    set it and prune as before.
  * **Clearer errors.** Borg failures answer with a status that names the
    cause (a lock, a missing passphrase, a missing repository) instead of
    500; deleting a repository with a filesystem mounted inside it is
    refused; a database a newer Borg UI migrated stops the start with a
    message.
  * **The server makes its data directory writable for its user** before it
    creates the database, and stops with a message when it cannot.
  * **Password checks and the database work of agent sessions and of the
    scheduler run off the event loop.**
  * **Two gaps in when a plan run may start are closed**, and a user who ran
    a repository wipe can be deleted.
  * Community installs show a sale notice from 23 November to 1 December.
* **A volume for the agents' temporary files** (#142). A Borg UI restore
  check extracts on the agent, in Full Archive mode the whole archive, and so
  far into the container's writable layer. The node pods
  (`node.backupMode=agent`) and the console pod (`cluster.mode=agent`) now
  write their temporary files to a volume of their own, at
  `/var/lib/k8s-borg/tmp` (`TMPDIR`): an `emptyDir` by default, with
  `node.tmpDir`/`cluster.tmpDir` to give it a `sizeLimit`, keep it in memory
  or use another `volume` on nodes with a small root disk. The pod empties
  the directory each time its container starts. A volume you mounted at
  `/tmp` for restore checks through `extraVolumes` is no longer used for
  them: move it to `tmpDir.volume`. See
  [Temporary files](https://k8s-borg.ioanalytica.com/features/borg-ui-agents#temporary-files).
* **A volume name used twice fails the render.** An entry of `extraVolumes`
  or `cluster.extraVolumes` that takes the name of a volume the chart adds to
  the same workload, or of another entry, made a workload Kubernetes refuses.
  `helm` now stops with a message that names the list, the name and the
  workload.

## 1.3.7

* **Borg UI main after 2.4.9.** The `borg-ui` submodule moves from the
  v2.4.9 release to Borg UI's `main` at 3e2f4f6b, thirteen commits later
  (agent 0.1.24.13; one database migration, applied on startup). Among them:
  * **Smaller Borg UI image** (karanhudia/borg-ui#1513). The runtime base
    drops cron, gnupg, htop, ncdu, net-tools and tree, swaps iotop for
    iotop-c, and upgrades the packages the Python base image ships, which
    fixes two HIGH findings in zlib1g; Python's test and lint tools leave the
    image. The UI image is about 170 MB smaller and has about a quarter fewer
    scanner findings. A removed tool a hook script needs can come back from
    the Packages page (`sudo apt-get install …`). With `borgUI.fuse.enabled`
    set to false there is no `sudo` in the container; there it takes an image
    built on the UI image with the tool added, set in `borgUI.image`.
  * **Restore checks on agent repositories** (karanhudia/borg-ui#1534): the
    canary file travels with the backup, and a cancelled check is no longer
    a failure.
  * **A schedule update keeps a due run** when the timing stays the same.
  * **Editing a backup plan keeps its source snapshot settings.**
  * **Job starters and operation controls run off the event loop**, so a slow
    database or Borg call no longer stalls the web server.
  * **An MCP server** at `/mcp` with read tools, a Pro feature of Borg UI.
    It answers only to MCP connections created in Borg UI; personal API
    tokens and login sessions are refused there, and an admin can switch it
    off or cap the access level.
* **The agent image upgrades its base image's packages** (#146), which fixes
  the HIGH findings in krb5-libs.

## 1.3.6

* **Borg UI 2.4.9.** The `borg-ui` submodule moves to the v2.4.9 release
  (agent 0.1.24; one database migration, applied on startup).

## 1.3.5

* **Borg UI 2.4.8.** The `borg-ui` submodule moves to the v2.4.8 release
  (agent 0.1.23, no database change).
* **rclone 1.76.0 in the agent image.** It fixes CVE-2026-111943 and
  CVE-2026-78661. It refuses a redirect from HTTPS to HTTP, so a remote that
  answers with one now fails: correct its endpoint in `rclone.conf`. The flag
  `--allow-https-downgrade` is no substitute: many backends, S3, WebDAV and
  Swift among them, refuse such a redirect anyway, and with the others
  credentials and data would travel unencrypted. The Borg UI images keep
  rclone 1.75.2 until Borg UI's runtime base moves.

## 1.3.4

* **Borg UI 2.4.7.** The `borg-ui` submodule moves to the v2.4.7 release
  (agent 0.1.23, no database change).

### Project and CI

* **A release candidate is tagged on its release's commit.** `X.Y.Z-rc.N`
  goes on the commit on `main` whose `Chart.yaml` says `X.Y.Z`, and `X.Y.Z`
  on the same commit once the candidate passed, so a release is the source
  its candidate tested and `main` stays one line. Until now each candidate
  was a commit of its own beside `main`. The build gives the chart the tag's
  version (`scripts/chart-release-version.sh`), a candidate shares the
  `CHANGELOG.md` entry of its release, and `CONTRIBUTING.md` describes the
  steps of a release.

## 1.3.3

* **Borg UI 2.4.6, as in 1.3.2.** The `borg-ui` submodule stays at the
  v2.4.6 release (agent 0.1.22, no database change).

### Project and CI

* **The daily CVE scan reports what matters.** `.github/workflows/cve-scan.yml`
  also scans the third-party images the chart runs (`busybox`,
  `alpine/kubectl`, `redis`) at the tags `values.yaml` gives them, next to
  ours at `latest` (`scripts/cve-scan-images.sh`). Code scanning gets CRITICAL
  and HIGH alone. The run fails, and a failed scheduled run is mailed, when an
  image has a CRITICAL or HIGH that a newer package version fixes; its summary
  lists them. Findings without a fix, and those with a fix k8s-borg cannot
  install yet, which `.github/cve-scan-accepted.yaml` lists with the reason
  and an expiry date, show in code scanning only.
  `tests/cve-scan-workflow.bats` covers the list, the gate and the summary.

* **"Try it locally" runs against each tag's chart and images.** `build.yml`
  calls `.github/workflows/try-locally.yml` once a tag's images and chart
  are in GHCR, signed and tagged, with the tag as the version: the run pulls that
  chart and installs it with the images it names, with the page and
  `examples/k3d/` of the tag's commit. It stands beside the release, which
  does not wait for it; a red run on an rc means the page or the release
  needs a fix before `X.Y.Z` is tagged. A manual run takes a version as
  well, to check a page change against a prerelease; the pull request run
  and the weekly run are as before. Until now the page met a release's real
  images only in the weekly run after the release: a release pull request's
  run ends with a notice, and one that changes the page for the next
  release fails against the published images (#122).

* **A release's tags appear only once it is signed.** A release pushed its
  images and its chart under their tags and signed them by digest
  afterwards, so a version was public and unsigned for minutes: Artifact Hub
  indexed 1.3.2 in that time and does not check an indexed version again, so
  it lists 1.3.2 as unsigned, and `cosign verify` failed for an image pulled
  in between. The images and the chart now go up by digest alone (the chart
  through a registry on the runner, as `helm push` tags what it pushes), the
  sign job signs those digests, and a new job, `tag`, sets the tags after
  it: the versions, `sha-…`, the shared Borg UI and runtime base tags,
  `latest` for a release, Artifact Hub's repository metadata and the chart's
  version last. A failed signature leaves no tag behind, and a tag moves
  only to the images of a later run: a late re-run of an older release's
  failed jobs leaves `latest` and the shared tags where a newer release put
  them. The
  server image builds on the runtime base by its digest, the chart job still
  waits for the image builds, and "Try it locally" and the GitHub Release
  wait for the tags. `tests/release-signing.bats` keeps the order (#133).

## 1.3.2

* **Borg UI 2.4.6, as in 1.3.1.** The `borg-ui` submodule stays at the
  v2.4.6 release (agent 0.1.22, no database change).

### Chart and images

* **A values schema.** The chart carries `values.schema.json`: Helm checks
  the values of every install, upgrade, template and lint against it, and
  Artifact Hub shows it as the chart's values reference, every parameter of
  `values.yaml` with its text and default. It refuses only what the chart
  cannot use either: a mode other than the listed ones (`node.backupMode`,
  `cluster.mode`, `cluster.backupMode`, `s3.onMountFailure`,
  `borgUI.redis.mode`), a value of the wrong kind (text for a list, a list for
  a switch, a fraction for a count) and a `borgUI.errorReporting.enabled`
  that is no boolean. What a release sets in another form passes as before:
  text as a number and numbers as text, as `--set`, `--set-string` and Flux
  `valuesFrom` deliver them, a switch as 0/1 or as text, a map or list empty
  as the other kind (`{}`, `[]`, `""`). The schema does not change how the
  chart reads a value: the text `"false"` still counts as on where a template
  tests a switch. It requires no key and refuses no key it does not list, so
  the chart's own message for the removed `app` and `config` sections stays,
  and so do its checks behind the schema (`helm --skip-schema-validation`,
  Helm 3.16 and later). `tests/values-schema.bats` keeps the schema in step
  with `values.yaml`.

* **Fewer known vulnerabilities in the images.** The agent image ships
  `etcdctl` and `etcdutl` 3.6.16 (3.6.15), built with a Go release that fixes
  the standard library CVEs of the old one, and no longer carries pip:
  nothing in a container runs it, and each of its copies brought pip's known
  CVEs and those of the setuptools code it vendors. The credentials
  resolver's default image is `alpine/kubectl:1.37.2` (1.37.1), on a current
  Alpine. Artifact Hub, which scans the chart's images, counted 79 known
  vulnerabilities in the agent image of 1.3.1 and 70 in the kubectl image,
  all of them with a fix; what stays in the agent image is msgpack, whose
  version Borg pins, and the Go libraries of rclone and etcd that have no
  fixed release yet.

## 1.3.1

* **Borg UI 2.4.6, as in 1.3.0.** The `borg-ui` submodule stays at the
  v2.4.6 release (agent 0.1.22, no database change).

### Chart and images

* **The chart on Artifact Hub.** It is listed at
  https://artifacthub.io/packages/helm/k8s-borg/k8s-borg, and `Chart.yaml`
  carries the `artifacthub.io/*` annotations the listing shows: the license,
  the category, links to the changelog, the signature check and the issues,
  and every image the chart can run, which Artifact Hub scans for known CVEs.
  `home` is the documentation site now. A release adds the lead sentences of
  its CHANGELOG entry as the version's changes and marks a version with a
  suffix as a prerelease (`scripts/artifacthub-annotations.sh`); it pushes
  `artifacthub-repo.yml` to the tag `artifacthub.io` of the chart's
  repository, which keeps versions with a suffix off the listing and names the
  publisher. The Bitnami-style `category`, `licenses` and `images`
  annotations, which Artifact Hub does not read, are gone; `busybox` and
  `alpine/kubectl` joined the image list. The listing shows all of this from
  this release on. `tests/artifacthub.bats` covers it.

### Documentation

* **The chart's README installs from the registry.** Artifact Hub shows the
  chart's `README.md`, whose install section had only the command for a
  checkout of the repository; the OCI install comes first now.

* **Install commands without a `<version>` placeholder.** The shell read it
  as a redirection, so the install command of the README and the render
  command of `examples/README.md` failed as copied. They take the latest
  release now, and say that `--version` picks another.

* **"Try it locally": the admin password is the one in the generated file.**
  The page said to sign in "with the password in `admin-password`", which
  could be read as the word itself.

## 1.3.0

* **Borg UI 2.4.6, as in 1.2.3.** The `borg-ui` submodule stays at the
  v2.4.6 release (agent 0.1.22, no database change).

### Chart and images

* **Signed images and chart, with SBOMs.** A release signs the agent, Borg UI
  and runtime base images and the chart with Sigstore cosign, keyless and by
  digest; the certificate names `build.yml` at the release tag. Every platform
  image now carries an SPDX SBOM next to its SLSA provenance, both covered by
  the signature of the image index. The GitHub Release is published only once
  the signatures verified. "Verify the images" in the README has the commands.
  `tests/release-signing.bats` keeps the workflows from dropping any of it.

* **Versions with a suffix are prereleases.** A tag such as `1.2.4-beta.1` or
  the chart revision `1.2.3-1` is published as a GitHub prerelease, never as
  the repository's Latest release, and no longer moves the images' `latest`
  tags.

* **Access modes for the chart's claims.** The claims of `persistence.cache`,
  `.ui` and `.uiAgent` asked for `ReadWriteMany` only, so on storage that
  offers only `ReadWriteOnce`, such as the local-path class of k3s and kind,
  they never bound. `persistence.<name>.accessModes` now sets what a claim
  asks for, and with `createPV` what its static PV offers; every pod that
  mounts a `ReadWriteOnce` claim has to run on one node. The default stays
  `[ReadWriteMany]`, so a release renders as before, also one upgraded with
  `--reuse-values` from an older chart. Kubernetes does not change the modes
  of an existing claim: set them before the install. A claim that never bound
  can be deleted first; the data of a bound one has to move to a new claim,
  named in `existingClaim`.
  `tests/chart-persistence.bats` covers it.

* **Borg UI's claim only with Borg UI.** The chart created the claim of
  `persistence.ui`, and with `createPV` its static PV, in every release, also
  without Borg UI (`borgUI.enabled: false`, the default), where no pod mounts
  it. On storage that binds a claim only for its first pod
  (`WaitForFirstConsumer`, such as the local-path class of k3s and kind) it
  stayed `Pending`, and `helm install --wait` and `helm upgrade --wait` waited
  for it until they timed out; elsewhere it held an unused volume. Both now
  come only with Borg UI; `cache` and `uiAgent` are unchanged, and so is a
  release with `existingClaim`, for which the chart creates neither. When a
  release has no Borg UI after an upgrade, Helm lets go of the claim and PV:
  with `persistence.ui.retain: true`, the default, they stay
  (`helm.sh/resource-policy: keep`), and Helm takes them back when Borg UI is
  turned on again; with `retain: false` the upgrade deletes them, and a volume
  the StorageClass provisioned goes with its claim unless its reclaim policy
  is `Retain`. What counts is the annotation they already carry: a `retain`
  changed in the same upgrade does not reach them. The claim was mounted only
  while Borg UI ran: to keep what an earlier Borg UI left in it, annotate it,
  and with `createPV` its PV, with `helm.sh/resource-policy=keep` before the
  upgrade. `tests/chart-persistence.bats` covers it.

* **The database dumps are in the cluster plan also when their directory is
  new.** With `cluster.backupMode=plan` the plan takes only the roots that
  exist when the console pod starts, and the dumps are written later, by its
  pre-backup hooks: a `borg.dbBackupLocation` not there yet, such as the
  default `/mnt/nfs/data/db-backup` without a volume at `/mnt/nfs` or a new
  directory on one, was left out, and the dumps were written but not archived
  (#110). The console pod now creates the directory before it registers the
  plan (`run-agent.sh`, with the engines the release configures in
  `BORG_DB_ENGINES`); one it cannot create, and a root on the dumps
  `register-backup-plan` leaves out, are named with a `WARNING`.

* **A warning when no root holds the database dumps.** The cluster backup
  archives the dumps only from its roots in `cluster.include`, and the chart
  does not add `borg.dbBackupLocation` there: with an engine configured and
  neither that directory nor one above it as an `R` root, every backup wrote
  the dumps but did not archive them, in plan and CronJob mode alike, and
  nothing said so. The notes of `helm install` and `helm upgrade` now end
  with a `WARNING` that names the `R` line to add. The paths are compared as
  `register-backup-plan` compares them; a root below the directory does not
  count. The notes do not look at `cluster.exclude`, whose patterns can still
  leave the dumps out. A warning, not a render failure: a release may archive
  the dumps some other way. `tests/chart-db-engines.bats` covers it.

* **A node agent whose start fails tries again soon.** With
  `node.backupMode=agent` the node pods still ran the loop of interval mode:
  when their start failed (`borg-init` while the repository server is not yet
  reachable, the login at Borg UI, the enrolment, the repository or the plan)
  or the agent ended, the pod stayed Running and Ready and slept
  `node.backupIntervalSeconds`, an hour by default, before it tried again; the
  node was enrolled an hour late. As an agent the container now ends with the
  status of the start, and the kubelet starts it again with its back-off (10
  seconds, doubling up to five minutes), as it does the console pod; the pod
  shows the failure as `CrashLoopBackOff`. `sh` stays PID 1 and reaps orphaned
  processes, as before. The node pods roll once in agent mode; interval mode
  is unchanged. `tests/chart-node-start.bats` runs the start command of both
  modes.

* **An admin password with a final newline logs in.** A value read with
  `--set-file`, or into a Secret with `kubectl create secret --from-file`,
  keeps the file's final newline. Borg UI (2.3.0 on) creates the admin without
  surrounding whitespace, but the reconcile Job logged in with the newline and
  stopped with "cannot log in as 'admin'" (HTTP 401). The reconcile Job and the
  agents' password fallback now try the password as it is first: an admin that
  an older Borg UI created with the newline keeps working. Only when that fails
  do they try it without its surrounding whitespace, as Borg UI strips it. The
  default password is rotated to the stripped form, which can also be typed in
  the login form. A configured password that is the default one, also once
  stripped, is accepted as before, with a warning in the Job's log on every
  run: change the admin's password in Borg UI, then configure the new one.
  `tests/admin-login.bats` covers both (#109).

* **A check schedule removed from the values is removed from Borg UI.** The
  agent pods rolled for it since #89, but `set-check-schedule` left the
  schedule it had set enabled (#91). It now records the cron it sets on the
  agent's volume and, once no cron is configured, removes the schedule while
  Borg UI still has that cron; a check schedule set by hand in Borg UI, or
  given another cron there, stays, also in releases without
  `borg.checkSchedule`. An agent that enrols anew (a new or rebuilt Borg UI)
  drops the record. A schedule set by an older version counts as the chart's
  after the first start with this one. `off` in `borg.checkSchedule` removes a
  pod's check schedule whoever set it, and in both schedules keeps a pod off
  `default` (for a backup plan: no schedule); an unquoted `off`, YAML's
  `false`, counts too. `tests/set-check-schedule.bats` and
  `tests/run-agent.bats` cover the scripts.

* **Per-host schedules: the right keys, and applied on change.** The keys of
  `borg.checkSchedule.perHost` and `borg.backupSchedule.perHost` are pod
  hostnames: `cluster.nodeName` itself for the console pod (default
  `k8s-borg-mycluster`), `k8s-borg-<node name>` for a node pod. values.yaml
  gave `console` as an example key, which no pod has; values.yaml and
  chart/README.md ("Check and backup schedules") now say which key is whose.
  The agents apply their schedules only when they start, and a changed
  schedule did not restart them: the console StatefulSet and the node
  DaemonSet now carry checksums of the schedule ConfigMaps, so a change rolls
  the pods that apply it (the console pod for its backup schedule in
  `cluster.backupMode=plan` only). The install notes name the perHost keys
  that no agent pod applies; a `k8s-borg-…` key counts as a node pod's, as
  the chart does not know the node names.

### Documentation

* **A documentation site, https://k8s-borg.ioanalytica.com.** VitePress in
  `site/`, published on GitHub Pages by `.github/workflows/site.yml` on every
  push to `main` that changes what it shows; pull requests build it. The guides
  that filled `chart/README.md` moved there, a page each, and restores have
  pages of their own (Restore, Disaster recovery). `chart/README.md` keeps the
  install, the parameters and the security posture, and the README the
  overview; the site includes those sections, and `CONTRIBUTING.md`,
  `SECURITY.md` and this changelog whole, instead of copying them. The
  messages and comments that pointed into `chart/README.md` (`backup-redis` on
  Dragonfly, the chart's checks of `rest://` and `borgUI.extraEnv`,
  `values.yaml`) now give the page's address. The README starts with a quick
  start, and no longer counts Borg UI's own features among k8s-borg's. A pull
  request that changes only `site/` is documentation only.
  `tests/site-includes.bats` checks every include and every address of the
  site in the repository, `tests/site-workflow.bats` the workflow, and
  `tests/site-links.bats` where a link of the included files leads: a
  repository path, also one that starts with a dot (#99), to GitHub or to the
  page that shows the file. The build fails on a link it leaves relative to
  the repository, which would lead nowhere on the site. The
  parameter table of `chart/README.md` was cut in two by the 1.0.21 upgrade
  note; the note now follows the table. The quick start names a path to back
  up (the defaults name none) and the base directory Borg 1 needs on the
  host; the rebuild of the repository server from its external copy waits
  for a running copy Job and resumes the copy only after `borg check`.

* **Try it locally: the whole chart in a throwaway k3d cluster.** A page of
  the site (`site/guide/try-locally.md`, linked from the README's quick start)
  takes a newcomer from nothing to a first backup and restore on one machine,
  with no host outside it: the release's repository server as the Borg host,
  Borg UI on SQLite without license or error-report traffic, the node and
  console pods as managed agents, the k3s datastore snapshot, and, optionally,
  a PostgreSQL dump with the credentials from the database's Secret. The
  cluster runs the k3s image the page is tested with
  (`k3d cluster create … --image rancher/k3s:…`), which Renovate updates. Its
  files are in `examples/k3d/`: the values, which set the chart's claims to
  `ReadWriteOnce` (`persistence.<name>.accessModes`), all that k3s's
  `local-path` storage offers, and the demo database.
  `tests/examples-k3d.bats` checks their keys against the chart, renders them
  and keeps the names the page and the files share together.

* **The datastore restores deal with the revision going back.** A restore
  takes the datastore back to the revision of the backup, and the kubelets,
  kube-proxy, CoreDNS and controllers that kept running stayed on the state
  before it: on kind (kubeadm), the kubelet kept the pods the restore removed
  and started no new ones; on k3d (k3s), CoreDNS kept a removed Service. Under
  Disaster recovery, the kubeadm restore now runs `etcdutl snapshot restore`
  with `--bump-revision 1000000000 --mark-compacted`, and the k3s restore with
  embedded etcd gives `k3s server --cluster-reset` a copy of the snapshot that
  `etcdutl` raised the same way (k3s has no option for it); with that, all of
  them carried on. The SQLite restore, which cannot raise it, restarts CoreDNS
  and the other controllers in pods afterwards. The k3s restores hand the
  server token over in `K3S_TOKEN` or as a file instead of on the command
  line, where other users of the node could read it, and say that a token the
  node's configuration names has to be the archived one (#98).

* **The Helm example matches the chart again.** `examples/helm/k8s-borg.yaml`
  pinned chart 1.0.4 and still set `config.*`, `app.*` and `borgUI.agent`,
  which the chart has since moved; it did not render. It is now modelled on a
  production release with every site-specific value replaced: node and
  cluster backups to a Hetzner Storage Box, database credentials from the
  operators' Secrets, Borg UI with OIDC, notifications and node agents, and a
  repository server for other clusters.
  `tests/examples-helm.bats` checks every key it sets against
  `chart/values.yaml`, renders it as is, without Borg UI and with the cluster
  backup as a Borg UI plan, and fails when it pins another chart version. The
  example Secrets carry exactly the keys the release references.

* **Plain manifests removed from `examples/`.** The Kustomize manifests showed
  a 1.0.4 deployment; with a current image their CronJob would have skipped S3
  without a word (no `S3_ENABLED`). The chart is the maintained way to deploy;
  `helm template` renders it to plain YAML.

* **The local stack's README no longer says managed agents need a paid plan.**
  On Borg UI's community plan, managed agents, repository registration, backup
  plans, plan runs, browsing and restores work for Borg 1 repositories; the
  Borg 2 repository format is what needs a paid plan, and the stack's agent
  uses one by default. The Licence section says so and gives the command for the
  community plan: `LICENSE_SYNC=false AGENT_BORG_VERSION=1 ./stack.sh up`.

* **Project documents.** `CONTRIBUTING.md` (with a DCO sign-off for
  contributions), `SECURITY.md` (private reporting through GitHub),
  `CODE_OF_CONDUCT.md`, issue forms and a pull request template. The README
  explains why to use k8s-borg, how it compares with Velero, K8up and VolSync,
  what it and the Borg UI server contact, and what costs money.

### Project and CI

* **`main` is the default branch.** `develop` is renamed to `main`, the one
  long-lived branch, with releases as tags on it, as in Borg UI; the stale
  `master` is gone. Lint & test runs on pushes to `main`, the chart is
  published from tags only, and the chart's icon is read from `main`.

* **Release notes from the changelog.** A release now starts with its
  `CHANGELOG.md` entry, followed by GitHub's list of pull requests
  (`scripts/changelog-section.sh`).

* **Dependency updates by Renovate.** Renovate opens weekly pull requests for
  the workflows' actions and the agent image's version pins
  (`.github/renovate.json`); "Dependency updates" in `CONTRIBUTING.md` says
  what it updates and what stays manual. Every action is now pinned to a
  commit, with its release in a comment, so a moved tag no longer changes a
  workflow. `tests/renovate-config.bats` keeps the pins and the exclusions.

* **Try it locally runs in CI.** `.github/workflows/try-locally.yml` runs the
  page's own commands in a k3d cluster (`tests/try-locally/run.sh`), with the
  files of the checkout: on a pull request that changes the chart,
  `examples/k3d/` or the page, with the pull request's chart, and every Monday
  with the latest release. A pull request whose chart names images not
  published yet, such as a release's, ends green with a notice and runs no
  cluster: the tag's build publishes them. Where the page clicks in Borg UI,
  the job runs the node plan and the cluster plan through Borg UI's API with
  the reconcile Job's admin token, then checks the archives with `borg list`
  and `borg extract`: the datastore snapshot and the k3s token, a file of the
  node's `/etc`, the database dump. `tests/try-locally.bats` checks that the
  page's blocks keep the shape the run reads, the workflow's paths, and that
  the workflow installs the k3d, and step 1 the k3s, that the page names.

* **Lint & test is faster.** The Borg end-to-end suite runs Borg 1 and Borg 2
  as jobs side by side instead of one after the other (7 and 14 minutes, 22
  for the job), and Borg 2 in two parts by file, behind the same required
  check `e2e`, which passes only when all of them do: a run takes about as
  long as the database suite, some 10 minutes. `tests/e2e/run.sh` takes the
  files to run next to the majors, and a new file of `tests/e2e` in no part
  of Borg 2 fails `tests/lint-test-workflow.bats`.
  A pull request that changes documentation alone (Markdown at the top level,
  `LICENSE`, `examples/`; `scripts/docs-only.sh`) skips the end-to-end jobs,
  and the unit tests, shellcheck and the chart lint still run; pushes to
  `main` and tag builds always run everything. `tests/lint-test-workflow.bats`
  and `tests/docs-only.bats` pin both.

* **A hung end-to-end job ends.** Every job of Lint & test has a time limit,
  the end-to-end ones about twice their longest run; before, a hung job held
  the run for six hours. `tests/e2e/db/run.sh` stops a server version after
  `E2E_DB_TIMEOUT` seconds (default 600) and fails it with what its tests were
  running and had printed: a hung `redis:7` had left the log empty for 40
  minutes (`tests/e2e-db-timeout.bats`).

* **The database suite says where its time goes.** Its summary gives the
  run's time and each server version's phases (image pull, servers started,
  tests, servers ready): a version's output comes in one piece when it is
  done, so its lines in a CI log all carry that time. On the GitHub runner the
  tests themselves take the time, and the suite is bound by CPU; 3 versions at
  a time stays the default.

* **The `borg-ui` submodule is cloned over HTTPS**, so a clone with
  `--recurse-submodules` needs no GitHub SSH key.

## 1.2.3

* **Borg UI 2.4.6.** The `borg-ui` submodule moves to the v2.4.6 release
  (agent 0.1.22, no database change).

## 1.2.2

* **Borg UI 2.4.5.** The `borg-ui` submodule moves to the v2.4.5 release
  (agent 0.1.22, no database change).

## 1.2.1

* **Borg UI 2.4.4.** The `borg-ui` submodule moves to the v2.4.4 release
  (agent 0.1.22, one database revision, applied at startup).

## 1.2.0

* **Borg UI 2.4.1.** The `borg-ui` submodule moves to the v2.4.1 release
  (agent 0.1.22, no database change).

  **Upgrade note:** Borg UI 2.4.1 sends the server's error reports to
  `https://t.borgui.com/e` by default. To keep them off, set
  `borgUI.errorReporting.enabled: false` (next entry) with this upgrade.

* **Switch for Borg UI's backend error reports** (`borgUI.errorReporting.enabled`,
  default `true` like the image). Borg UI 2.4.1 and later send the
  server's errors (request exceptions, 5xx responses, startup and migration
  failures, failed jobs) to `https://t.borgui.com/e`. The chart always renders
  `ERROR_REPORTING_ENABLED`, so `false` turns them off for the instance; older
  images ignore it. The browser's analytics and error reports stay a per-user
  preference. New `borgUI.extraEnv` appends EnvVar objects to the UI
  container; a name the chart already sets fails the render.

* **Archive names in UTC.** The default archive name template is now
  `<node>-{utcnow:%Y-%m-%d-%s}` (was `{now:…}`) in `register-backup-plan`
  and `borg-backup`. `{now}` is local time, which repeats an hour when
  daylight saving time ends: a backup that runs again in the repeated hour
  gets the name of the one an hour before and fails with "Archive … already
  exists". On the Alpine images `{now:%s}` was also not the Unix time but
  the local wall time read as UTC. The `borg.archiveNameTemplate` comment
  recommends `{utcnow:…}` for custom templates. Existing archives keep their
  names; after the update the timestamps in new names move back by the UTC
  offset once.

* **rclone 1.75.2 in the agent image**, the current stable release, which
  includes the 1.75.1 fixes for CVE-2026-88013 to -88018 and CVE-2026-88044
  to -88046 (two of them critical: auth-proxy bypasses in `rclone serve s3`
  and the rc server). The image takes the official static build from
  downloads.rclone.org in a fetch stage instead of Alpine's package: Alpine
  3.24 ships 1.74.1 without fixes for these CVEs, and its `v1.74.1-DEV`
  build string kept scanners from reporting them. `docker/rclone.env` pins
  version and checksums (from the release's PGP-signed `SHA256SUMS`);
  `tests/rclone-pin.bats` keeps the Dockerfile's ARG defaults equal to it.
  The UI image's rclone comes from borg-ui's runtime base and moves to
  1.75.2 with the `borg-ui` pin.

* **Borg UI without `privileged` where FUSE allows it** (`borgUI.fuse`). The
  Borg UI server mounts through FUSE for server-side backups of SSH sources,
  cloud mirrors of SSH repositories and "Mount archive"; browsing and
  restoring do not need it. FUSE needs `/dev/fuse` allowed by the device
  cgroup, `SYS_ADMIN` and the setuid `fusermount3`, and containerd lets only
  privileged containers and devices assigned by a device plugin open
  `/dev/fuse` (a hostPath mount of it fails with "Operation not
  permitted"). So the UI keeps FUSE and stays privileged by default, and
  two new ways run it unprivileged:
  * `borgUI.fuse.deviceResource` names a FUSE device plugin's resource
    (e.g. `squat.ai/fuse`). The UI pod requests one unit and runs with
    `capabilities.drop: [ALL]` plus `CHOWN`, `DAC_OVERRIDE`, `FOWNER`,
    `SETGID`, `SETUID`, `SYS_ADMIN`, privilege escalation for
    `fusermount3`, seccomp `RuntimeDefault` and AppArmor `Unconfined`
    (containerd's default profile denies `mount`). The reconcile Job does
    not request the device.
  * `borgUI.fuse.enabled: false` drops FUSE: the same capabilities without
    `SYS_ADMIN`, no privilege escalation, seccomp `RuntimeDefault`. The three
    FUSE features then fail, and so does `sudo` in the container, which
    package install commands such as `sudo apt-get` rely on; everything
    else works.

  Both profiles were checked against the published `k8s-borg-ui:2.4.0`
  image: the server starts and logs in with either, `borg mount` works
  with the device profile, and fails without `SYS_ADMIN`, with
  `no-new-privileges` or with `/dev/fuse` only bind-mounted.
  `borgUI.containerSecurityContext` now defaults to `~`; a value you set
  still replaces the computed one, and an explicit `{}` still renders no
  securityContext, so existing releases render unchanged.

* **Redis backups recognise Dragonfly** (#76). Dragonfly has no `SYNC`, so
  `backup-redis` failed on it only at the snapshot transfer. An instance
  that reports `dragonfly_version` now fails at once with rc 2 and a pointer
  to the new Dragonfly section in `chart/README.md`: snapshots to S3, backed
  up through `cluster.s3Buckets`, and how to restore them.

* **Restore scripts** (#72, #73, #74, #75):
  * `restore-postgres`, `restore-mariadb`, `restore-mysql` and
    `restore-mongodb` take `--from <instance>`: the dumps of that instance,
    restored into the server of the given credentials file. Without it the
    instance is still the credentials file's name. A path, or an instance
    without dumps, is refused before anything is dropped.
  * `restore-postgres <db> --use-list FILE` passes the list to
    `pg_restore -L`. A list that matches no entry of the dump, or has a
    line pg_restore would skip, is refused before the target is dropped.
  * `restore-mongodb` leaves out mongorestore's "don't know what to do with
    subdirectory" lines, which mongorestore 100.14 prints for every database
    of an `--all` restore with an oplog. Its other output and exit status
    are unchanged.
  * `chart/README.md` describes the extract step of a restore, PostgreSQL
    into another operator, and MongoDB into another server.

## 1.1.9

* **Borg UI 2.4.0.** The `borg-ui` submodule moves to the v2.4.0 release.
  The agent version stays 0.1.21 and the database schema is unchanged.
* **Agent version between Borg UI releases** (#77). When the `borg-ui` pin
  lies past a release and changed the agent, both images carry the agent
  version with the pin's distance from that release appended (Borg UI
  2.3.10-64-g… → agent 0.1.21.64), so enrolled agents are offered the new
  code.
* **Credentials resolver image: `alpine/kubectl:1.37.1`.** The init
  container that resolves `secretRef` database credentials defaulted to
  `bitnamilegacy/kubectl:latest`, a frozen mirror that no longer gets
  security fixes and whose `latest` tag cannot be tracked. Its script is now
  POSIX sh and runs in BusyBox's ash, so the default is the small, maintained
  and version-pinned `alpine/kubectl`. A `databases.credentialsResolver.image`
  of your own needs `kubectl`, `sh`, `base64`, `od` and `awk`; Bash is no
  longer required.

## 1.1.9-rc.1

* **Borg UI 2.3.10-62-ga7219d4d6.** The `borg-ui` submodule moves back to
  upstream main (a7219d4d6). Agent 0.1.21 and the database schema are
  unchanged.

## 1.1.9-beta.13

* **Borg UI unchanged:** 2.3.10-52-g2e4031646 (the beta.12 pin), agent
  0.1.21, database schema unchanged.
* **Database dumps for every common engine, the cluster datastore, SQLite on
  application volumes, and an external copy of the repository server.** The
  agent image gains `etcdctl`/`etcdutl`, MongoDB's `mongodump`/`mongorestore`,
  the MySQL 8.4 client, `valkey-cli` and the helpers below. Node backups stay
  on the node's own file systems.
* **License: AGPL-3.0-only throughout** (#44). The chart's SPDX headers and
  `Chart.yaml` said Apache-2.0 while the repository's `LICENSE` was the
  AGPL-3.0; all of them now say `AGPL-3.0-only`. The README describes what the
  chart deploys today and lists the licenses of the third-party software in
  the images.
* **Repository server: an external copy, `repoServer.offsite`** (issue #54).
  * A CronJob mirrors every repository below the data directory to an rclone
    remote — S3-compatible storage, an SFTP target such as a Hetzner Storage
    Box, or any other — for the case that the server's storage fails. Off by
    default. A mirror, not a second backup: deletions and compactions reach
    the copy with the next run.
  * `borg-offsite-copy` copies one repository at a time; one that does not
    exist locally is never touched on the remote, so a server on a new, empty
    volume does not empty the copy. No lock and no passphrase: Borg 2 seals
    its locks with the repository key. Each repository is copied in Borg's
    write order (segments or packs, then what refers to them, then the
    deletions) and copied again when a client wrote to it or held a lock
    meanwhile; a run that cannot settle a repository fails, the others are
    copied all the same.
  * The job reads the server's volume read-only, as the server's user, on its
    node, without root or capabilities. `rcloneConfig`, `sshKey` and
    `knownHosts` each from a value or an existing Secret; `schedule`,
    `timeZone`, `suspend`, `bwlimit`, `transfers`, `retries`, `extraArgs`.
  * `chart/README.md` describes the restore: the server rebuilt from the copy
    (with umask 077 — rclone leaves the files readable for everyone), Borg 1
    clients that saw a newer state, and reading a copy directly with Borg 1
    and Borg 2 for each kind of target.
  * Tested end to end against Garage and an SFTP target that runs `borg
    serve`, for Borg 1 and Borg 2.

* **Redis and Valkey: consistent RDB snapshots** (issue #52).
  * New engine `databases.redis` (off by default), for Redis and Valkey
    alike: instances with a static key=value `config` (`host`, `port`,
    `user`, `password`, `tls`, `cacert`, `insecure`), an `existingSecret`,
    or a `secretRef` resolved by the credentials resolver; the default user
    when no user is set.
  * `backup-redis` streams the server's own RDB snapshot over the
    replication protocol: `<instance>.rdb` of a standalone server, or one
    `<instance>-slots-<range>.rdb` per primary of a cluster with
    `<instance>-cluster-nodes.txt`. Mode 600, no extra compression, every
    failure rc 2. A failed dump leaves the previous one in place: a
    cluster's files are renamed into place one after another once all are
    complete, so only a failing rename could leave a mixed set.
  * `redis-rdb-sync` does what `valkey-cli --rdb` does and tells a Valkey
    server its version, without which Valkey 9 cannot send a hash field with
    a TTL of its own. It makes every connection of a dump, `INFO` and
    `CLUSTER NODES` included, and with TLS checks the server's name: `host`,
    and a cluster's nodes by their announced hostname or their IP address.
    `valkey-cli` joins the image, for work from the console pod.
  * The backup user needs `+info +sync +replconf +cluster|nodes`. A restore
    places the RDB file as the server's `dump.rdb` and starts it; documented
    in `chart/README.md`, "Restoring Redis and Valkey", not scripted.
  * Tested end to end against Redis 7 and 8 and Valkey 8 and 9, standalone
    and as a cluster of three primaries.

* **CloudNativePG credentials** (issue #48). A `secretRef` to CloudNativePG's
  `<cluster>-superuser` Secret (`usernameKey: username`,
  `passwordKey: password`, `host: <cluster>-rw.<ns>.svc`) works as it is; the
  chart README gains a table of the PostgreSQL operators' Secrets, and
  `values.yaml` an example. Tested against CloudNativePG 1.30.1 with the
  superuser, a managed role with `pg_read_all_data` and the application
  owner.

* **Credentials resolver: values passed as they are** (issue #61). Every
  instance value reaches the resolver's script as one single-quoted word: a
  `$(…)`, a backtick or a `$VAR` in a host or user no longer runs or expands
  in the init container. Secret values keep their trailing line breaks: the
  MariaDB and MySQL files write every value double-quoted with `\n`/`\r`
  escapes, which both clients read back; pgpass and MongoDB's file cannot
  carry a line break, and the resolver stops with the instance and field
  named, not the value. pgpass now also escapes `:` and `\` in host and port.

* **MySQL and Percona Server 8.4: `databases.mysql`** (issue #51).
  * A new engine, configured like `databases.mariadb` (static `config`,
    `secretRef` or `existingSecret`), off by default. `backup-mysql`,
    `backup-cluster-mysql` and `restore-mysql` dump and restore with MySQL's
    own client 8.4, shipped in `/opt/mysql` with the glibc it runs on (from
    the official `mysql:8.4.11` image, pinned by digest; about 29 MB, 10 MB
    compressed), in the files, modes and restore modes of MariaDB. The dumps
    carry no GTIDs.
  * Measured with the MariaDB client against MySQL 8.4: the dump succeeds
    without a warning, but every table with a generated column fails its
    restore (`ERROR 3105`), and the full dump copies system tables MySQL
    refuses and the source's GTIDs. `backup-mariadb` and `restore-mariadb`
    therefore fail with rc 2 against a MySQL server, and the MySQL scripts
    against a MariaDB server, naming the engine to use.
  * `tls: false` on a MySQL `secretRef` instance writes `ssl-mode=DISABLED`
    and `get-server-public-key`.
  * The image's MariaDB client gets its authentication plugins
    (`mariadb-connector-c`): before, it could not log in as a
    `caching_sha2_password` (MySQL's default), `ed25519` or `parsec` user.
  * An error of a MariaDB/MySQL backup or restore is reported once, not
    again by every subshell it ends.
  * Tested end to end against MySQL 8.4 and Percona Server 8.4 with GTIDs
    on, and against the Percona Operator for MySQL's Secrets.

* **Database dumps: the whole PostgreSQL instance, uncompressed dumps,
  `restore-mariadb`, only the configured engines, end-to-end tests** (issues
  #45, #46, #47, #55).
  * Only the engines a release configures are dumped: those with
    `databases.<engine>.enabled` and at least one instance or an
    `existingSecret`. One chart helper decides it; only these engines get
    their credentials volume, are published to the cluster agent and
    attached as pre-backup hooks (plan mode), and run in the cluster CronJob,
    which gets them as `BORG_DB_ENGINES` and runs the new
    `backup-cluster-databases` instead of every engine's wrapper.
  * `backup-postgres` dumps the instance as `pg_dumpall` covers it:
    `globals.sql` (roles, password hashes, memberships, role settings,
    tablespaces) and one `<db>.dump` (`pg_dump -Fc -Z0`) per database,
    `postgres` and `template1` included. The plain `<db>.sql.gz` is gone:
    `pg_restore -f` writes the SQL of a dump, `-l`/`-L` restores selected
    objects. A user without superuser rights gets the roles without their
    passwords, and the dump ends with rc 1, a warning in Borg UI.
  * Dumps of both engines are no longer compressed, so that Borg
    deduplicates them: a second archive of an unchanged instance adds next to
    nothing. Every dump file is mode 600, and a failing dump leaves the
    previous one in place. The MariaDB dumps leave out the dump date.
  * The per-database MariaDB dumps carry the events again (`-E`; the flag
    was `-e`, extended inserts).
  * `restore-postgres` restores the whole instance (`--all`), one database
    (with `-j`, its properties included), one database under another name
    (`--as`), or the roles alone (`--globals`), also into a PostgreSQL server
    before 17, whose rejections of the newer `pg_restore` it accepts.
  * New `restore-mariadb`: the whole instance from the full dump (`--all`),
    one database, or one under another name (`--as`).
  * `databases.mariadb.instances[].tls: false`: the credentials resolver
    writes `skip-ssl`, for a server without TLS, which the image's MariaDB
    client refuses by default (a MariaDB before 11.4 without a certificate).
  * The dumps and restores are tested end to end against PostgreSQL 13–18
    and MariaDB 10.11, 11.4 and 11.8 (`tests/e2e/db/`), in CI on every push.
  * Usage, files and privileges: `chart/README.md`, "Database dumps".

* **The node backup snapshots the cluster datastore** (#49,
  `node.datastoreSnapshot.enabled`, off by default). A node backup read
  etcd's data directory or k3s's `state.db` while they were written, which
  is not a consistent copy. Now each node pod snapshots its node's datastore
  before the backup: k3s with embedded etcd and kubeadm's etcd with
  `etcdctl snapshot save` (at the node's IP, without the host network;
  `hostNetwork: true` for etcd on localhost only), k3s with SQLite with
  SQLite's online backup, read-only. The k3s server token or kubeadm's PKI
  goes along, since the restore needs them. Nodes without a datastore skip
  the step. The snapshot holds every Secret of the cluster in clear text: it
  is written to a memory-backed volume of the pod, archived under
  `var/lib/k8s-borg/datastore`, and removed after the run. In interval mode
  `run.sh` takes it; in agent mode the chart publishes `datastore-snapshot`
  and `datastore-snapshot-clean` to the node agent and attaches them to the
  node plan as its last pre-backup hook (continuing on error) and its first
  post-backup hook (run whatever the result). A failed snapshot does not
  stop the file backup, and fails the run (in Borg UI: a warning). The
  restore for each datastore is in the chart README.
* **The image carries `etcdctl` and `etcdutl` 3.6.15**, the official release
  build, checksummed per architecture.
* **`register-backup-plan` keeps hooks it does not own.** With
  `BORG_PLAN_OWNED_AGENT_SCRIPTS` (set on node agents) only those hooks are
  replaced or removed; the plan keeps every other hook, such as one chosen
  in Borg UI. `BORG_PLAN_POST_AGENT_SCRIPTS` attaches post-backup hooks.
* **Consistent copies of SQLite databases on application volumes** (#53,
  `node.sqlite.enabled`, off by default). The node backup read an
  application's SQLite file and its `-wal` or `-journal` file at different
  moments, which under write load gave a corrupt copy more often than not.
  Now the databases listed in `node.sqlite.databases` (namespace, claim, path
  in the volume) are copied first with SQLite's online backup, by the new
  `sqlite-copy`: each node pod resolves the claim to its volume through the
  API and copies the databases on its node, read-only through `/node`, with
  the application's locks honoured. The copies are single files, mode 600,
  in their database's journal mode, archived under
  `var/lib/k8s-borg/sqlite/<namespace>/<pvc>/` and removed after the run. A
  database that cannot be copied fails the step with rc 2; the others are
  still copied, and the file backup runs. The node pods get a ServiceAccount
  of their own (`get` on the listed claims and on PersistentVolumes), an
  `emptyDir` on the node's disk for the copies, and `HostToContainer` mount
  propagation on `/node`, so that CSI volumes mounted after their start are
  visible. In interval mode `run.sh` makes the copies; in agent mode the
  chart attaches `sqlite-copy` and `sqlite-copy-clean` to the node plan like
  the datastore snapshot. No new binary: the image's Python has the
  `sqlite3` module. Tested end to end against applications writing under
  load in WAL and rollback-journal mode, with the SQLite of Alpine, Debian 12
  and Debian 11 (`tests/e2e/db/sqlite.bats`). Usage and restore: chart
  README, "SQLite databases".
* **Node backups stay on the node's own file systems** (#64). Interval-mode
  node backups (`borg-backup`) and the node plans `register-backup-plan`
  writes run `borg create` with `--one-file-system` (appended to the plan's
  custom flags, once). Mounts below a `node.include` root (kubelet, CSI and
  Longhorn volumes, NFS shares, btrfs subvolumes) are skipped; every root is
  still archived, the SQLite copies and the datastore snapshot included.
  Cluster backups are unchanged. A partition of the node below a root is
  stored as an empty directory, without a word from Borg: the new
  `node-skipped-mounts` names each one from the pod's mount table, as a
  warning before every interval run and at the start of every agent-mode
  node pod. Tested end to end with a tmpfs below a root and one as a root
  of its own (`tests/e2e/lifecycle.bats`).
* **A node plan without sources is disabled** (#58). When no root of
  `node.include` exists on a node, `register-backup-plan` disables the
  node's plan in Borg UI and logs why, instead of leaving it with its old
  sources and hooks. It is not deleted, which would drop its run history;
  the next pod start with a root enables it again. Cluster plans are left
  unchanged as before.
* **Credentials resolver Roles per release namespace** (#66). The Role and
  RoleBinding `db-credentials-rbac.yaml` renders in a `secretRef` namespace
  hash the release's namespace with the target namespace, as the
  `node.sqlite` Roles do: releases of the same name in two namespaces no
  longer collide.

* **MongoDB dumps and restores** (#50). `databases.mongodb` adds MongoDB to
  the cluster backup, configured like the other engines: a static `config`,
  an `existingSecret`, or a `secretRef` resolved at pod start, either to a
  whole connection string (`uriKey`, e.g. the MongoDB Community operator's
  `connectionString.standard`) or from `host`, `port`, `options` and user and
  password keys (Percona operator, Bitnami chart). An instance's credentials
  file is the YAML file `mongodump`/`mongorestore` read with `--config`, so
  the password never shows on a command line; a database in the URI's path
  (the Community operator's `…/admin?…`) is handed to the tools as
  `authSource`, as they would otherwise dump or restore that database alone.
  * `backup-mongodb` dumps an instance into one uncompressed archive,
    `<instance>/<instance>.archive`, mode 600, the users and roles included;
    on a replica set with the oplog of its own run (`--oplog`). The
    collections are written one after the other, so that two dumps of
    unchanged data are the same bytes and Borg deduplicates them. A sharded
    cluster (mongos) is refused; any failure fails the backup with rc ≥ 2
    and keeps the previous archive.
  * `backup-cluster-mongodb` runs it for every instance, in the CronJob and,
    published to the cluster agent, as the plan's pre-backup hook.
  * `restore-mongodb` restores the whole instance (`--all`, the oplog
    replayed; `--no-oplog` without), one database (dropped and created
    again), or one database under another name (`--as`); a database the
    archive does not hold is refused before anything is dropped. With an
    oplog, `--all` restores the users and roles first, so that the replay
    keeps a session the restored users would otherwise end. The user needs
    the `restore` role, and for `--all` with an oplog `root` or `anyAction`
    on `anyResource` as well: the replayed oplog starts with the last entry
    before the dump, often a command.
  * The image carries `mongodump` and `mongorestore` from Alpine's
    `mongodb-tools` (100.14.1; the package's six other tools are removed)
    and `mongodb-admin`, a small pymongo helper for what they cannot do:
    the server's topology, the config with the URI's database moved, dropping
    a database collection by collection (the `restore` role may not drop a
    database), and whether an archive holds an oplog.
  * The credentials resolver reads Secret keys with a `.` in their name.
  * `tests/e2e/db/mongodb.bats` runs dump, Borg archive and extract, and
    every restore mode against MongoDB 7 and 8 (replica sets and a
    standalone server), comparing each restore with a fingerprint of the
    source.

### Upgrade notes

* Node archives may shrink: a `node.include` root that contained mounts of
  other file systems no longer archives them, a partition of the node
  itself included (e.g. `/var/lib` of its own under `R /node/var`). Give
  every partition to keep its own `R` root; the node pod's log names the
  ones skipped.
* The credentials resolver's Roles and RoleBindings
  (`<fullname>-db-<hash>`) are renamed once: Helm deletes the old ones and
  creates the new ones in the same upgrade.
* `databases.<engine>.enabled: true` without instances and without an
  `existingSecret` now fails every render, with a message naming the engine.
  Before, it failed only where the cluster workloads were rendered (not with
  `cluster.enabled: false`). Configure the engine or set `enabled: false`.
* The dump files change their names: `<db>.sql.gz` and `<db>.dump.gz`
  (PostgreSQL) become `globals.sql` and `<db>.dump`; `<db>.sql.gz` and
  `<instance>-full-dump.sql.gz` (MariaDB) become `<db>.sql` and
  `<instance>-full-dump.sql`. The first successful dump removes the old
  `*.gz` files of its instance directory. To restore from an archive made
  before, `gunzip -k` the file first.
* `borg.dbBackupLocation` needs room for the uncompressed dumps, several
  times the size of the gzipped ones.
* A PostgreSQL backup user without superuser rights turns every cluster
  backup into a warning (roles without passwords). See "Privileges of the
  backup user" in `chart/README.md`.
* A MariaDB server without TLS needs `tls: false` (secretRef instances) or
  `skip-ssl` in its static config.
* A MySQL or Percona server under `databases.mariadb` now fails its backup
  with rc 2 (its dumps did not restore): move the instance to
  `databases.mysql`. MySQL's client knows no `skip-ssl`: in a static config
  write `ssl-mode=DISABLED` and `get-server-public-key` instead; a `secretRef`
  instance with `tls: false` gets them from the resolver.

## 1.1.9-beta.12

* **Borg UI 2.3.10-52-g2e4031646**, for a 24-hour integration test. The
  `borg-ui` submodule pins our fork's `io/integration` branch at 2e4031646
  (upstream main with fixes not yet merged there). Agent 0.1.21 (offered as
  an upgrade to agents installed outside the chart); the database schema
  changes (Alembic c4e532c20d7b).

### Upgrade notes

* Going back to 1.1.9-beta.11 or earlier: run `alembic downgrade -1` while
  still on this image, which deletes only the hooks that name an agent
  script; otherwise the older image fails at startup with "Can't locate
  revision".

## 1.1.9-beta.11

* **Borg UI 2.3.10-43-gb45ce0f58.** The `borg-ui` submodule moves to
  upstream main b45ce0f58. Agent 0.1.20 and the database schema are
  unchanged.

## 1.1.9-beta.10

* **Borg UI unchanged:** 2.3.10-36-g5e15222d5, agent 0.1.20, database
  schema unchanged.
* **Plan-mode cluster backups mount the S3 buckets fresh before each run**
  (#39). The console pod mounts its buckets when it starts and keeps the
  mounts as long as it runs, often for days, and s3fs's caches go wrong on
  such a mount: archives of plan-mode clusters showed directories with two
  entries and directory listings that no longer changed (deleted files gone,
  new ones never shown), while every CronJob archive of the same days was
  complete, since each CronJob run mounts fresh. The new agent script
  `s3-remount-buckets` unmounts every listed bucket and mounts it again with
  the probe and the `s3.onMountFailure` policy of the start; a busy mount is
  detached and its s3fs ended. In `cluster.backupMode=plan` it is the first
  pre-backup hook, ahead of `s3-verify-listing` and `s3-check-mounts`, and
  continues on error like them. Ending the s3fs of a busy or failed mount now
  matches the bucket name literally: a dot in a bucket name no longer also
  matches another bucket's s3fs (also in `s3-mount-bucket`).
* **The console pod reaps orphaned processes.** Its main process, the agent,
  does not collect the exit status of processes left to it, such as an s3fs
  that ends after its unmount or the watcher of busybox `timeout`; they stayed
  as zombies until the pod restarted, and a remount on every plan run would
  have added one per bucket per run. The pod now shares its process
  namespace (`shareProcessNamespace: true`), so the pause container is PID 1
  and reaps them.

### Upgrade notes

* The console pod rolls once (`shareProcessNamespace`). At its start the
  cluster plan's pre-backup hooks become `s3-remount-buckets`,
  `s3-verify-listing` (with `s3.verifyListing`), `s3-check-mounts`, the
  database dumps; as before, hooks changed in Borg UI are replaced.
* Each plan run now mounts every bucket fresh: about a second per bucket,
  and for a bucket that cannot be mounted the probe's `S3_PROBE_TIMEOUT`
  (30 s), once in `s3-remount-buckets` and once more in `s3-verify-listing`.
  Such a bucket is reported twice in the run, by `s3-remount-buckets` and by
  `s3-check-mounts`.
* The tag `1.1.9-beta.9` was built again from the merge of #39, chart and
  images under the same version. A cluster that had fetched the 1.1.9-beta.9
  chart before keeps it, since Flux does not fetch a chart again under the
  same version: its pods run the new image, which carries
  `s3-remount-buckets`, but the old chart neither publishes nor attaches it.
  Use 1.1.9-beta.10.

## 1.1.9-beta.9

* **Borg UI 2.3.10-36-g5e15222d5.** The `borg-ui` submodule moves to
  upstream main 5e15222d5. Agent 0.1.20 and the database schema are
  unchanged.
* **Keyfile modes for `borg.encryption`** (#20). Borg's key files now go to
  the `persistence.uiAgent` volume, next to the agent's `config.toml`: every
  backup workload sets `BORG_KEYS_DIR=/etc/borg-ui-agent/borg-keys`, in every
  mode, so the key of a keyfile repository survives the pod (the cluster
  CronJob's next run, a rollout of the DaemonSet or the console pod). The
  chart therefore accepts `keyfile`, `keyfile-blake2` (Borg 1),
  `keyfile-aes-ocb` and `keyfile-chacha20-poly1305` (Borg 2), which it
  refused until now. Repositories that exist are not affected: none of them
  can be a keyfile repository, and the repokey and authenticated modes keep
  their key in the repository. The new env variable rolls the backup pods
  once. The chart README's *Keyfile modes and where the keys live* says how
  to export a key (do it after the first backup), that an agent reset removes
  `config.toml` only, and that Borg UI never gets the key.
* **The chart README explains how to apply a changed Secret** (#27). The
  reconcile Job runs once per Helm revision, so a changed Secret referenced
  through `existingSecret` (a notification password, the OIDC client secret,
  the license) reaches Borg UI only with the next revision. The new section
  *Changing a referenced Secret* gives the `helm upgrade` and
  `flux reconcile … --force` commands and notes that the agent pods roll.
* **S3 sources list every file again.** The image's s3fs 1.97 (Alpine's
  package) showed only two entries of a directory without a directory object
  of its own, which is how rclone and most S3 writers leave directories,
  once that directory's stat cache entry had expired (15 minutes by default):
  the check that recognizes such a directory stored its two-key probe as the
  directory's listing. Borg then archived those two files. This hit
  long-lived mounts (the app pod) and any backup walk that reached a
  directory more than 15 minutes after listing its parent. The image now
  builds s3fs 1.97 from the release with the upstream fix (s3fs-fuse #2929,
  not yet in a release) instead of installing the package.
* **Cluster backups check the S3 mounts first.** Before `borg create`, each
  mounted bucket's files are compared with the bucket's listing through the
  S3 API (rclone). A bucket whose mount misses objects, or that is no longer
  mounted, is mounted again and checked once more; if objects are still
  missing, the backup is written anyway and the run fails, naming the bucket
  and some of the missing keys.
  `s3.verifyListing: false` switches the check off.
* **One S3 bucket that cannot be mounted no longer stops the cluster backup**
  (#26). Until now a bucket that did not answer its first listing stopped the
  pod's start, so the app pod went into CrashLoopBackOff and no bucket was
  backed up. s3fs cannot tell a missing bucket from a wrong region, wrong
  credentials or an unreachable endpoint, so the new `s3-mount-buckets`
  decides by count: such a bucket is skipped with a warning that names it,
  and the start stops only when no listed bucket can be mounted. The mount
  directory of a skipped bucket is removed, so the archive does not show it
  as an empty bucket. Before `borg create`, `borg-backup` checks that every
  listed bucket is mounted: a bucket that is not mounted makes the run end
  with a warning, and no bucket mounted is an error; the other sources are
  archived either way. In `cluster.backupMode=plan` the same check runs as
  the plan's first pre-backup hook, `s3-check-mounts`, registered with
  `continue_on_error`: the backup runs whatever the check finds, and Borg UI
  shows a failed check as a warning. `s3.onMountFailure: fail` keeps the
  hard stop at the start.
* **Plan-mode cluster backups check the S3 listings and mount lost buckets
  again** (#34). In `cluster.backupMode=plan` the console pod keeps its S3
  mounts for its whole life, and the listing check of the CronJob did not run:
  the long-lived mount, the one the s3fs listing bug hit, went unchecked, and a
  bucket skipped at the start or whose s3fs died stayed unmounted until the pod
  started again. With `s3.verifyListing` on (the default) the chart publishes
  `s3-verify-listing` to the cluster agent and attaches it as the plan's first
  pre-backup hook, ahead of `s3-check-mounts`, so that a bucket it mounts again
  counts as mounted. It continues on error like `s3-check-mounts`: a bucket
  that still misses objects ends the run with a warning in Borg UI, after the
  backup (the CronJob fails such a run; Borg UI cannot fail a plan run after
  its backup). s3fs puts itself into a session of its own, so a bucket mounted
  again from the hook stays mounted after the hook ends or is cancelled.
* **A failed reconcile Job says why, and the reason stays** (#29). Every
  request of the Job is bounded in time; the health wait gives up on a single
  attempt after 10 s instead of curl's own 300-s connect timeout, which let
  one dropped connection use up the whole wait. A failed request names curl's
  message or the HTTP status with what the server said (a validation error's
  field and message, never the rejected input; known secrets masked), and the
  `FATAL` line carries it. The health wait prints a progress line every 30 s.
  The reason is kept in three places: the Job and its pod stay for a day
  instead of 10 minutes, the last log lines land in the pod status
  (`terminationMessagePolicy: FallbackToLogsOnError`), and the Job writes the
  `FATAL` line with its revision to the reconcile-status ConfigMap as
  `lastError`, which the gated agent pods print while they wait in
  `wait-for-reconcile`. The next successful run removes it.

### Upgrade notes

* The console pod and the DaemonSet roll once for the new `BORG_KEYS_DIR`;
  the cluster CronJob picks it up with its next run.
* Cluster archives written through a long-lived s3fs mount by an earlier
  image (above all the console pod in `cluster.backupMode=plan`) can miss
  files of a bucket. The first cluster run with this image archives the
  bucket's full listing; archives from before the upgrade keep what they
  hold, so compare them with the bucket before relying on them.
* New value `s3.verifyListing` (default `true`). Each check costs two
  listings of the bucket through the S3 API and one walk of its mount, once
  per cluster run; a bucket that is mounted again is checked again, which
  repeats all three.
* A run that fails the check exits with an error after archiving, so the
  CronJob's pod restarts it (`backoffLimit: 5`) with a new mount.
* New value `s3.onMountFailure` (default `skip`, or `fail` for the previous
  behaviour). A bucket that cannot be mounted costs `S3_PROBE_TIMEOUT` (30 s)
  at the start, and with `s3.verifyListing` once more in each cluster run,
  which tries to mount it again. A cluster run with a skipped bucket ends
  with a warning: the CronJob logs it and exits 0, as for Borg's own
  warnings.
* In plan mode the cluster plan gains the pre-backup hook `s3-check-mounts`
  at the next start of the console pod. A bucket skipped at the start stays
  unmounted until the pod starts again, and each plan run warns until then.
* In plan mode with S3 and no database dump, the console pod now sends the
  plan's pre-backup hooks on every start, and Borg UI replaces all hooks of
  the plan with that list. A hook added to the cluster plan in Borg UI is
  then gone after the next start (with a database dump this was already so).
  The chart attaches only its own hooks; `cluster.agentScripts` publishes a
  script but does not attach it.
* New value `borgUI.reconcile.ttlSecondsAfterFinished` (default `86400`,
  until now fixed at 600): how long a finished reconcile Job and its pod are
  kept. Each revision has its own Job, so a kept Job does not block the next
  upgrade.
* `borgUI.reconcile.waitSeconds`: image pull time plus this wait must stay
  below the release timeout (HelmRelease `spec.timeout`, `helm --timeout`),
  or raising it only moves the failure from the Job to the release.

## 1.1.9-beta.8

* **Borg UI 2.3.10-34-g49099c8c0.** The `borg-ui` submodule moves to
  upstream main 49099c8c0. Agent 0.1.20 (offered as an upgrade to agents
  installed outside the chart); the database schema is unchanged.
* CI runs on Ubuntu 26.04 with Helm 4.3.0 pinned; the chart and the image
  contents are not affected.

### Upgrade notes

* No value changes; the rendered manifests differ only in the image tags.
* Borg UI's usage analytics are on for every user who has not declined
  them (banner at first login, or Preferences); they now go to the Borg UI
  project's own service instead of Umami.
* A `borg.version` other than 1 or 2 now fails the repository registration:
  Borg UI accepts only these Borg majors.

## 1.1.9-beta.7

* **Borg UI 2.3.10-27-gcdd5712c9.** The `borg-ui` submodule moves from our
  integration branch (54ee5563) to upstream main cdd5712c9. Agent 0.1.19
  (offered as an upgrade to agents installed outside the chart); the database
  schema is unchanged.
* **The UI image tag names the pinned commit.** `borgUI.image.tag` is
  `git describe` of the pin (`2.3.10-27-gcdd5712c9`); a plain `X.Y.Z` only
  when the pin is exactly the release tag `vX.Y.Z`. borg-ui's `VERSION` file
  says 2.3.10 for every main commit since that release, and a tag reused for
  a new pin overwrote the image an older chart still pointed at.
  `docker/ui-app-version.sh` computes the string for CI and
  `docker-build-server.sh`; the release fails when the chart names another.
* **New value `borg.encryption`**, the mode of the repositories the pods
  create (empty = the major's default: `repokey-blake2` for Borg 1,
  `repokey-aes-ocb` for Borg 2). A mode the chosen `borg.version` lacks fails
  the render with the valid list. Keyfile modes are refused for now: their
  key would live in the pod and be lost on restart (#20). An existing
  repository is never touched.
* **New value `borgUI.notifications`**: the reconcile Job creates or updates
  Borg UI notification channels by name. An `email` entry is assembled from
  relay, login, sender and recipients with the password from a Secret; any
  other Apprise service takes its whole URL from a Secret (`serviceUrl`).
  Only the settings an entry names are enforced, channels under other names
  are never touched, nothing is deleted. Failures are warnings; the Job still
  completes.
* **`register-repo` records the mode `borg-init` created.** Borg 2
  repositories were recorded as `repokey-blake2` (a Borg 1 name); they are
  now recorded under Borg UI's name (`repokey-aes-ocb` by default,
  `authenticated` for `authenticated-sha256`). `borg-init` and
  `register-repo` share the mapping in `borg-encryption.sh`.
  `authenticated-blake3` is refused: Borg UI has no name for it.
* **A pod moves its own record to a changed `BORG_REPO`.** After a change of
  the repository base the pod used to find its old record by name and keep
  working on the old URL. Now it sends the new path to Borg UI and requests
  a resync, as long as the record belongs to this node's agent, has the same
  Borg major and the same encryption mode, and the new path is `ssh://`.
* **`borg-init` blames a repository it cannot reach on the repository.**
  Borg 2's run-time errors (denied key, refused path, host down) were
  reported as "a bug in borg-init"; only a first line `usage: ` now counts as
  a rejected command line.
* **`borg-mount` no longer leaves a Borg 2 process behind after the
  unmount.** Borg 2 now mounts in the foreground of its own session and
  `borg-mount` returns once the mount is up; `BORG_MOUNT_TIMEOUT` (seconds,
  default 300) ends a mount that does not come up.

### Upgrade notes

* `borg.encryption` and `borgUI.notifications` are empty by default; with
  both empty the rendered manifests do not change.
* A pod now **stops at start with a message** naming both sides where it
  used to carry on silently: a record with its name but another path that
  belongs to another agent or to none, has the other Borg major, or a local
  `BORG_REPO`; `BORG_REPO` held by another record; Borg UI refusing the move;
  and a move whose record carries another encryption mode. The last one hits
  every Borg 2 record registered by an earlier release (stored as
  `repokey-blake2`) as soon as the repository base changes: correct the
  record's mode, or remove the record without deleting data so the pod
  registers it anew. A pod whose record already has the path `BORG_REPO` is
  not affected.
* `BORG_ENCRYPTION=authenticated-blake3` now stops `borg-init` and
  `register-repo`.
* The UI image tag has the form `2.3.10-27-gcdd5712c9`. The UI itself still
  shows 2.3.10 (it reads borg-ui's `VERSION`); the full string is in the
  image tag and its `org.opencontainers.image.version` label.
* Notification URLs with the email options `use_pgp=` or `pgpkey=`, which
  apprise 2.0.0 removed, now fail.

## 1.1.9-beta.6

* **New value `s3.region`**, the SigV4 region of the S3 endpoint. It reaches
  s3fs as `endpoint=<region>` (env `S3_REGION`). S3 servers that check the
  region, such as Garage, refuse every request s3fs signs for its default
  `us-east-1`. Empty keeps the s3fs options as before.
* **A bucket that does not answer now stops the pod's start.** s3fs reports
  success and leaves a mount behind even with a wrong region, wrong
  credentials, a missing bucket or an unreachable endpoint; the first access
  then blocks until s3fs is killed, while s3fs keeps polling the server. The
  new `s3-mount-bucket` lists every fresh mount within `S3_PROBE_TIMEOUT`
  seconds (default 30); on failure it removes the mount, ends s3fs and stops
  with the bucket, endpoint and region in the message.
* **Borg UI unchanged:** 2.3.8, agent 0.1.17, database schema unchanged.
