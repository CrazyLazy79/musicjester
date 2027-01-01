# Code signing policy

Music Jester does not currently sign its Windows files. The Windows installer
and portable ZIP are unsigned, and tagged releases publish the unsigned
installer.

If signing is added later through SignPath Foundation, the free code signing
is provided by [SignPath.io](https://signpath.io), with a certificate from
[SignPath Foundation](https://signpath.org).

## Scope

Only Music Jester Windows installers built by the GitHub Actions workflow in
this repository would be submitted for signing. Third-party components are not
signed with this certificate.

## Team roles

- **Committers and reviewers:** [CrazyLazy79](https://github.com/CrazyLazy79),
  repository owner and sole maintainer.
- **Approvers:** [CrazyLazy79](https://github.com/CrazyLazy79). Each release
  signing request needs manual approval.

## Privacy policy

See [PRIVACY.md](PRIVACY.md). Music Jester does not collect personal data and
does not include analytics or tracking. Data stays on the user's device,
except for the network services that the user chooses to use, such as YouTube
Music and optional Last.fm scrobbling.
