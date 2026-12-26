# Borg UI agents

With `node.backupMode=agent` or `cluster.mode=agent` (see
[Modes](/guide/configuration#modes)), the chart enrolls the backup pods at a
[Borg UI](https://github.com/karanhudia/borg-ui) server as managed agents and
registers their repositories, check schedules and backup plans there. This page
covers what the chart sets up for them; for Borg UI itself, see the
[Borg UI documentation](https://docs.borgui.com).

## Agent pre/post-backup scripts

You can publish pre/post-backup scripts to a managed agent as a map of
filename → script body. They are mounted read-only and executable at
`/etc/borg-ui-agent-scripts` and become selectable as pre/post-backup hooks in a
Borg UI backup plan. The agent only ever runs scripts from this allow-list — the
server sends a script *name*, never a path. Scripts run on the agent with
`stdout`/`stderr` kept separate; exit code `0` = success, `1` = warning (the
backup still runs), `>1` = failure.

Scope matters — publish scripts to the agent that actually has the data and
secrets they need:

- **`cluster.agentScripts`** (needs `cluster.mode=agent`) → the **cluster** agent, in
  the console pod. Use this for cluster-backup scripts (DB dumps etc.) — that pod is
  where the cluster source/DB secrets live. The chart adds `backup-cluster-<engine>`
  for each enabled database and, with `s3.enabled`, `s3-remount-buckets`
  (unmounts every listed bucket and mounts it fresh) and `s3-check-mounts` (exit
  `1` when a listed bucket is not mounted) and, with `s3.verifyListing` as well,
  `s3-verify-listing` (the CronJob's listing check, which also mounts a lost or
  skipped bucket again); in `cluster.backupMode=plan` they are the plan's
  pre-backup hooks, in the order `s3-remount-buckets`, `s3-verify-listing`,
  `s3-check-mounts`, the dumps. The console pod mounts its buckets when it
  starts and keeps them as long as it runs, so the fresh mount before each
  plan run gives the plan path what each CronJob run has. A failing S3 script
  does not stop the backup (`continue_on_error`); a failing database dump does.
  The console pod shares its process namespace, so that the pod's pause
  container reaps the s3fs processes that end after an unmount.
- **`node.agentScripts`** (needs `node.backupMode=agent`) → each **node** agent.
  Use this for node-local scripts. Node pods do not have the cluster secrets.

```yaml
cluster:
  mode: agent
  agentScripts:
    backup-cluster-postgres: |
      #!/bin/sh
      # borg-ui: Dump the cluster Postgres before backup
      pg_dumpall > /mnt/cluster/db.sql
```

## Check and backup schedules

A managed agent takes its `borg check` schedule from `borg.checkSchedule` and
the schedule of its backup plan from `borg.backupSchedule`. Each pod looks up
its own hostname in `perHost` and falls back to `default`:

| Pod | Hostname, the `perHost` key |
| --- | --- |
| console pod (`cluster.mode=agent`) | `cluster.nodeName` itself (default `k8s-borg-mycluster`) |
| node pod (`node.backupMode=agent`) | `k8s-borg-<node name>`, e.g. `k8s-borg-node01` on node `node01` |

The console pod applies the backup schedule with `cluster.backupMode=plan`. In
`cronjob` mode the CronJob runs the cluster backup on `cluster.schedule`; left
empty, it takes the console pod's `perHost` entry (`"off"` suspends the
CronJob), else every six hours. `default` does not apply to the CronJob.

```yaml
cluster:
  nodeName: k8s-borg-mycluster
borg:
  checkSchedule:
    default: "0 3 * * *"
    perHost:
      k8s-borg-mycluster: "0 4 * * 0"   # the console pod: cluster.nodeName
  backupSchedule:
    default: "0 2 * * *"
    perHost:
      k8s-borg-mycluster: "0 */4 * * *"
      k8s-borg-node01: "30 2 * * *"     # the node pod on node node01
```

A key that is no pod's hostname is never read: the pod it was meant for runs
on `default`. `helm install` and `helm upgrade` list the keys that no agent pod
applies; a key that starts with `k8s-borg-` counts as a node pod's, as the chart
does not know the node names.

The agents apply their schedules when they start, so a change rolls the pods
that apply it: `borg.checkSchedule` the console pod (`cluster.mode=agent`) and
the node pods (`node.backupMode=agent`), `borg.backupSchedule` the node pods
and, with `cluster.backupMode=plan`, the console pod. The section counts as a
whole: a change to one node's key rolls every pod that applies the section.

A check schedule removed from the values is removed from Borg UI as well:
`set-check-schedule` records the cron it set on the agent's volume
(`/etc/borg-ui-agent/check-schedule-owned`) and removes the schedule only
while Borg UI still has that cron for the repository. A check schedule set by
hand in Borg UI, or given another cron there, stays, and so does every one in
a release without `borg.checkSchedule`. The record holds for the Borg UI the
agent is enrolled at: an agent that enrols anew, at a new or rebuilt server,
drops it. It is written from this version on: a schedule set by an older
version counts as the chart's once a pod has started with the new version and
found it still set. Removed in the same update, it stays in Borg UI; turn it
off there, or with `off`.

`off` removes a pod's check schedule whoever set it, and keeps the pod off
`default`; `default: "off"` does so for every pod without a `perHost` entry.
For a backup schedule `off` means a plan without schedule, also with a
`default`. An unquoted `off` is read as `false` by YAML and counts as `off`.

```yaml
borg:
  checkSchedule:
    default: "0 3 * * *"
    perHost:
      k8s-borg-node02: "off"   # no check schedule on node02, also none set by hand
```

A removed backup schedule turns the plan's schedule off, as
`register-backup-plan` rewrites the whole plan.

## Restore checks

A restore check of Borg UI restores files of a repository's latest archive to
a temporary directory on the agent, verifies them and removes them again.
`borg.restoreCheck` sets its schedule and what it restores. The keys are the
pod hostnames of the [check and backup schedules](#check-and-backup-schedules),
and the cron runs in `timezone`:

```yaml
borg:
  restoreCheck:
    default:
      schedule: "5 3 * * *"
      paths: [node/etc/hostname, node/etc/systemd]
    perHost:
      k8s-borg-mycluster:                   # the console pod: cluster.nodeName
        schedule: "20 5 * * 0"
        paths: [mnt/nfs/data/app/config.yaml]
      k8s-borg-node02:
        schedule: "off"                     # no restore check on node02
```

An entry in `perHost` replaces `default` as a whole: the paths of `default` are
not used for a pod with an entry of its own.

- **`paths`** are paths in the archive, files or directories, without a leading
  slash: `node/etc/hostname` in a node's archive, `mnt/…` in the cluster's. A
  path that is not in the archive fails the check. An agent from 0.1.29 on
  compares the restored files with the archive by size and SHA-256; an older
  one only makes sure that they can be extracted. The comparison reads the
  paths from the repository a second time, so keep them small.
- **Without `paths`** Borg UI adds a small canary file to the backups it runs
  and restores that. The first check needs a backup made since. The backups of
  the cluster CronJob have no canary: with `cluster.backupMode=cronjob` the
  chart refuses a restore check without paths for the console pod.
- Borg UI's **Full Archive** cannot be set from the values, and is turned off
  for a repository whose restore check is.

Pick a minute at which no backup of the repository runs or has just ended. A
restore check fails at once while Borg UI lists the repository's archives,
which it does after a backup
([karanhudia/borg-ui#1787](https://github.com/karanhudia/borg-ui/issues/1787)).

The agents apply the restore check when they start, and a change rolls the
console pod and the node pods that run as agents. A cron, path list or time
zone changed in Borg UI is set back at the next start. An entry removed from
the values removes the schedule from Borg UI, unless its cron or paths were
changed or Full Archive was turned on there since (the record is
`/etc/borg-ui-agent/restore-check-schedule-owned`).
One set by hand in a release without `borg.restoreCheck` stays. `off` removes
the schedule whoever set it. The path list stays in Borg UI in each case.

The option "restore check after backup" of a backup plan is not part of the
values. `register-backup-plan` rewrites the whole plan when an agent pod
starts, which turns the option off again.

## Temporary files

A managed agent writes its temporary files to a volume of its own, mounted at
`/var/lib/k8s-borg/tmp` with `TMPDIR` pointing there, instead of the
container's writable layer. What matters is the restore check of Borg UI: the
agent extracts the archive into a temporary directory, verifies it and removes
it again.

- **Full Archive** extracts the whole archive. The volume needs as much free
  space as the archive's original size, on every node whose agent runs such a
  check.
- **Probe Paths** and the canary check extract a few files only.

By default the volume is an `emptyDir` on the node's disk without a size
limit, so a large check still uses the node's ephemeral storage. Set it up
per agent, the node pods under `node.tmpDir`, the console pod under
`cluster.tmpDir`:

| Value | Effect |
| --- | --- |
| `sizeLimit` | On the node's disk, the kubelet evicts the agent pod when the volume grows past it: the check fails, and the pod starts again with an empty volume. It is a threshold, not reserved space; a node with less free disk than the limit still runs short first. |
| `medium: Memory` | The files are kept in memory and count against the pod's memory limit. Only for small checks. Here `sizeLimit` is the size of the volume: a check that needs more fails for lack of space. |
| `volume` | Any volume source in place of the `emptyDir`, for nodes with a small root disk. `sizeLimit` and `medium` do not apply to it. |

```yaml
node:
  backupMode: agent
  tmpDir:
    # A volume per node pod from a storage class, removed with the pod.
    volume:
      ephemeral:
        volumeClaimTemplate:
          spec:
            accessModes: [ReadWriteOnce]
            storageClassName: local-path
            resources:
              requests:
                storage: 200Gi
```

In a volume you name, each pod works in a directory of its own,
`<namespace>/<workload>/<node name>` (the console pod: `cluster.nodeName`), so
the pods may share one claim or host path, also with other releases. That
holds within one cluster: two clusters that share such a volume, with the same
namespace, release and node names, would use the same directories.

An agent pod empties its directory each time its container starts: the volume
outlives a restart of the container, and the archive of an interrupted check
would stay otherwise. Keep nothing of your own in that directory.

The path `/tmp` stays free for a mount of your own. The agent no longer writes
its temporary files there, so a volume mounted at `/tmp` for restore checks
through `extraVolumes` is no longer used for them: move it to `tmpDir.volume`.
The agent empties only its own directory in it: remove what earlier checks
left elsewhere in that volume, or use a new one.
