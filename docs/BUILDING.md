# Building

LinWIN is a Bash script; no native compilation is required.

## Static validation

From the repository root:

```bash
bash -n linwin.sh
shellcheck --severity=warning linwin.sh
```

The repository includes .shellcheckrc. These checks do not execute disk operations.

## CI packages

The build workflow validates source files and produces a DEB, a portable TAR.GZ archive and SHA256SUMS. The release workflow accepts version tags or a manual version input and uploads packages to a draft GitHub release.

Build dependencies include bash, shellcheck, dpkg-dev, fakeroot, tar and gzip. Consult the workflow files for exact packaging steps.

Package generation and checksum verification do not establish runtime safety.
