# Adding media

How to copy films and TV into Jellyfin's library on the container
(`192.168.1.201`, LXC 200 on pvecamect). Media goes into `/media` on the
container, which Jellyfin sees as `/media` too.

## Before you start

- **Deploy key:** the commands use the KeePassXC entry
  `hosted-jellyfin.deploy-key` through its SSH agent, so KeePassXC must be
  unlocked. `-i ansible/secrets/deploy_key.pub` picks the matching key from the
  agent, and `IdentitiesOnly=yes` stops SSH offering every other agent key first.
  Run the commands from the repo root.
- **Free space:** the library volume is about 836 GB. Check what's left with:

  ```sh
  ssh -o IdentitiesOnly=yes -i ansible/secrets/deploy_key.pub root@192.168.1.201 df -h /media
  ```

- **Speed:** copying over WiFi is slow. For big batches, plug the laptop in with
  a cable.

## Folder layout

Jellyfin identifies titles from folder and file names, so name them like this:

```
/media/movies/
  Blade Runner (1982)/
    Blade Runner (1982).mkv
    Blade Runner (1982).en.srt          # subtitles: same name + language
/media/tv/
  The Expanse (2015)/
    Season 01/
      The Expanse S01E01.mkv
      The Expanse S01E02.mkv
    Season 02/
      ...
```

- One folder per film, named `Title (Year)`. The year makes matching reliable.
- TV: one folder per show, then `Season 01`, `Season 02`…, with `SxxEyy` in each
  episode's file name.
- Extras (trailers, behind the scenes) go in an `extras` folder inside the
  film's folder.

Libraries are created in Jellyfin's dashboard. Point a **Movies** library at
`/media/movies` and a **Shows** library at `/media/tv`.

## Quick way: one film

`add-movie` copies a single video file into its own folder under
`/media/movies`, named after the file:

```sh
./add-movie "$HOME/Videos/Blade Runner (1982).mkv"
```

This creates `/media/movies/Blade Runner (1982)/Blade Runner (1982).mkv`. Name
the file `Title (Year)` first so Jellyfin matches it. If it's interrupted, run
it again to carry on.

## Quick way: TV episodes

`add-episodes` copies one or more episodes of a show into season folders under
`/media/tv`. Give it the show's folder name, then the files:

```sh
./add-episodes "The Expanse (2015)" "$HOME/Videos/The Expanse S01E01.mkv" "$HOME/Videos/The Expanse S01E02.mkv"
```

This creates `/media/tv/The Expanse (2015)/Season 01/` with both files in it.
The season comes from the `SxxEyy` in each file name; if any file has none,
nothing is copied. If it's interrupted, run it again to carry on.

## Copying with rsync

From the repo root. Create the top-level folders once:

```sh
ssh -o IdentitiesOnly=yes -i ansible/secrets/deploy_key.pub root@192.168.1.201 mkdir -p /media/movies /media/tv
```

One film (its folder and everything in it):

```sh
rsync -av --partial --progress -e "ssh -o IdentitiesOnly=yes -i ansible/secrets/deploy_key.pub" \
  "$HOME/Videos/Movies/Blade Runner (1982)" root@192.168.1.201:/media/movies/
```

A whole folder of films:

```sh
rsync -av --partial --progress -e "ssh -o IdentitiesOnly=yes -i ansible/secrets/deploy_key.pub" \
  "$HOME/Videos/Movies/" root@192.168.1.201:/media/movies/
```

From a USB disk plugged into the laptop: the same, with the disk's path as the
source, for example `/run/media/gsej/<disk>/TV/` to `/media/tv/`.

- **Trailing slash:** a source ending in `/` copies the folder's *contents*;
  without it, the folder itself is copied into the destination. Above, the
  single film has no slash (so its folder is created), and the whole-folder
  examples have one (so you don't get `/media/movies/Movies/`).
- **Dry run first:** add `-n` to see what would be copied without copying.
- **Interrupted?** Run the same command again. `--partial` keeps half-copied
  files, so it carries on instead of starting over, and anything already copied
  is skipped.

## Copying with a file manager

For drag and drop, add this to `~/.ssh/config` on the laptop (with the full
path to the repo):

```
Host jellyfin
    HostName 192.168.1.201
    User root
    IdentityFile ~/repos/hosted-jellyfin/ansible/secrets/deploy_key.pub
    IdentitiesOnly yes
```

Then open `sftp://jellyfin/media` in Dolphin or Nautilus. It also shortens the
commands here: `ssh jellyfin …` and `rsync -av --partial --progress … jellyfin:/media/movies/`.

## Getting Jellyfin to see it

Jellyfin notices new files on its own after a while. To pick them up straight
away: Dashboard → Libraries → **Scan All Libraries**.

If a title is matched wrongly or not at all, check the folder name first (title
and year). Then, in Jellyfin, open the item → ⋮ → **Identify** to choose the
right match by hand.

## Removing or renaming

To delete something, open it in Jellyfin → ⋮ → **Delete Media**. This removes
the file itself, for good. The option only appears for users allowed to delete:
Dashboard → Users → the user → **Allow media deletion from**.

To rename, or to delete without the UI, use SSH, then rescan the library:

```sh
ssh -o IdentitiesOnly=yes -i ansible/secrets/deploy_key.pub root@192.168.1.201 'rm -r "/media/movies/Blade Runner (1982)"'
ssh -o IdentitiesOnly=yes -i ansible/secrets/deploy_key.pub root@192.168.1.201 'mv "/media/tv/Expanse" "/media/tv/The Expanse (2015)"'
```

Or do it in the file manager over `sftp://jellyfin/media`.

## Notes

- **`/media` is not backed up.** The volume is left out of vzdump
  (`backup = false` in `infra/main.tf`), so keep the originals somewhere else.
  Jellyfin's own config and metadata (`/opt/jellyfin/config`) are included.
- **Deleting in Jellyfin is permanent:** `/media` is mounted writable (see
  `app/docker-compose.yaml`), and there's no recycle bin or backup.
- **Ownership:** copied files belong to root in the container. That's fine,
  because Jellyfin runs as root in its Docker container, so it can read and
  delete them.
