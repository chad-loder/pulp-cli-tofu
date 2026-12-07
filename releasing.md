# Releasing

Releases are tags on `main`, named like `0.1.0`. `pulp-cli-tofu` and `pulp-glue-tofu`
share one version.

1. On a branch, write the changelog and set the version:

   ```sh
   version=0.1.0
   towncrier build --yes --version "$version"
   bump-my-version bump --new-version "$version" --allow-dirty
   ```

2. Open a pull request and merge it once `CI green` passes.
3. Tag the merge commit and push the tag:

   ```sh
   git tag -a "$version" -m "Release $version"
   git push origin "$version"
   ```

   The Release workflow builds the tag, attests the sdists and wheels, and attaches them
   to a GitHub release. It refuses a tag that is not on `main` or does not match the
   version.
4. Run `bump-my-version bump patch` on a branch and merge it, to return `main` to a
   development version.

To check a downloaded release file:

```sh
gh attestation verify pulp_cli_tofu-0.1.0-py3-none-any.whl --repo chad-loder/pulp-cli-tofu
```
