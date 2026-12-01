# Contributing

Contributions should preserve the project's narrow support claims, privilege
separation, supply-chain checks, and explicit credential trust model.

## Development checks

Run the credential-free suite before opening a pull request:

```sh
make test
```

When available, validate GitHub Actions syntax as well:

```sh
actionlint
```

Finish with:

```sh
git diff --check
git status --short --branch
```

CLI tests use fixtures and do not contact AWS or the host metadata address.
The Linux container-runtime test is a separate host-network check and requires
the explicit prerequisites documented in
[docs/container-runtimes.md](docs/container-runtimes.md).

## Pull requests

- Use a focused branch and keep unrelated local changes out of the commit.
- Explain the user or operator impact, security boundary, and support claim
  affected by the change.
- Keep credential-free local and hosted macOS/Ubuntu checks green.
- Resolve actionable review conversations before merge.
- Do not add a release marker unless the pull request intentionally stages and
  publishes a release through [docs/releasing.md](docs/releasing.md).

## Validate a native Homebrew user-mode upgrade

Use a disposable macOS VM or test Mac with a graphical login, a clean test
user, no existing agent service, and no real AWS profile or credentials.
Keep the test in user mode. It changes that test user's LaunchAgent and
default AWS configuration; do not run it on a daily-use or managed machine
as a substitute for a disposable host.

1. Set up a prior release from a reviewed historical formula revision in a
   disposable copy of the tap. Use the same formula name and Homebrew prefix
   for both versions. For the auto-clear comparison, use v0.4.4 as the old
   release and v0.4.6 or later as the new one. Record the package version,
   enable a saved auto-clear duration (for example,
   `aws-metadata auto-clear 1h`), and capture the running launchd job PID.
2. Advance the test tap to the reviewed newer formula and run
   `HOMEBREW_NO_AUTO_UPDATE=1 brew upgrade aws-metadata-agent`. Record
   `aws-metadata version` and inspect the running PID again before reloading.
   If it already changed, the stale-process comparison is inconclusive;
   establish what restarted it before drawing a conclusion.
3. Run `aws-metadata setup --mode user`. Verify that setup succeeds, the
   launchd job has a new PID, and the user-mode endpoint responds. Confirm
   that the LaunchAgent still uses the Homebrew `opt` path and that its
   server path resolves into the new keg. A PID change alone may be a crash
   or unrelated relaunch; a changed package version alone proves only what
   is on disk. Use the observations together.
4. Verify that the saved duration still appears in
   `aws-metadata auto-clear status` and the fresh broker has no profile
   selected. Run `python3 tests/installer-state.py -v` from the target source
   revision to check the real guard's no-profile response handling with
   synthetic inputs. This test covers the behavior separately; it does not
   prove that the live broker experienced an active-to-inactive transition.
5. Record only versions, PIDs, exit codes and pass/fail observations. Do not
   save raw launchd dumps, AWS configuration, or authentication logs. Remove
   the test installation in user mode and discard the VM or test account.

To read only the PID rather than logging the full job definition:

```sh
job="gui/$(id -u)/com.github.so1omon563.aws-metadata-agent.broker"
launchctl print "$job" | awk '$1 == "pid" && $2 == "=" {print $3; exit}'
```

An empty PID is not a passing observation. The procedure is not a claim of
native validation until the before/after results are recorded.

## Documentation examples

Project-specific examples belong in public documentation only when they add an
integration pattern not already clear in the authoritative upstream material.

Before committing an example:

- replace real profile names with fictional names such as
  `example-nonprod`;
- replace account IDs, identities, tenant or client IDs, application IDs,
  private endpoints, role and MFA ARNs, and user names with unmistakable
  placeholders;
- never include credentials, tokens, passwords, browser cookies, real
  `status --json` profile objects, or raw authentication logs;
- link to the official upstream or AWS document that defines the underlying
  behavior; and
- state the evidence boundary when an application, SDK, runtime, host, or
  identity-provider flow has not been validated.

The official [aws-runas documentation](https://mmmorris1975.github.io/aws-runas/)
is authoritative for upstream configuration and behavior. Project docs should
explain this agent's integration boundary rather than reproduce a complete
upstream manual.

## Release work

Normal feature and documentation pull requests remain marker-free. Release
metadata, tags, assets, and Homebrew publication follow the dedicated
[release process](docs/releasing.md).

## Security reports

Do not open a public issue for a suspected vulnerability. Follow
[SECURITY.md](SECURITY.md).
