# Contributing

Thanks for helping out!

## Adding an image or version

1. If it is a new version of an existing runtime, add one line to `images.json` (family, build arg, version, tag). Nothing else is needed.
2. For a new runtime, create `<family>/Dockerfile` following the existing ones: install `tini iproute2 ca-certificates curl git tzdata`, create the `container` user with uid 988, copy `entrypoint.sh`, `USER 988:988`, `ENTRYPOINT ["/usr/bin/tini", "-g", "--"]`, `CMD ["/entrypoint.sh"]`. Add a runtime check to `runtime_check` in `scripts/test.sh`.
3. Run `scripts/test.sh <tag>` and make sure it passes.

## Checks

```bash
shellcheck entrypoint.sh scripts/*.sh
docker run --rm -i hadolint/hadolint hadolint --ignore DL3008 - < java/Dockerfile
scripts/test.sh
```

## Commits

Use [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `ci:` ...).
