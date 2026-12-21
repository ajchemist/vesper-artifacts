# vesper-artifacts

Prebuilt artifacts that vesper nodes download and install at boot. Every artifact is built from public sources
with pinned inputs. Consumers pin each artifact's sha256 in their own configuration and verify it before use.

| Artifact | Inputs | Build |
|---|---|---|
| `openssh-<version>-al2023-<arch>.tar.gz` (`/opt/openssh`) | [build/openssh.env](build/openssh.env): source sha256 + OpenSSH release key signature, Amazon Linux 2023 image digest, dnf release | [build/openssh.sh](build/openssh.sh), [workflow](.github/workflows/openssh.yml) (GitHub Actions, manual dispatch) |

The build is reproducible: building locally with the same inputs yields the same sha256.

```sh
. build/openssh.env
docker run --rm -v "$PWD:/w:ro" -v "$PWD/out:/out" "$AL2023_IMAGE" bash /w/build/openssh.sh
```
