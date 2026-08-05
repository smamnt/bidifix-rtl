# Security

## Design

BidiFix never enables a remote-debugging TCP port. It launches the installed ChatGPT executable with Chromium's `--remote-debugging-pipe` transport. On POSIX systems, the child receives only two inherited file descriptors: fd 3 for commands and fd 4 for replies. No listener socket is created.

The app has no sandbox exceptions, accessibility permission, automation permission, network client entitlement, telemetry, update service, or credential storage.

Optional launch-at-login support uses Apple's `SMAppService.mainApp` API and requires an explicit first-run choice. It does not install a privileged daemon or write a custom LaunchAgent.

Only the trusted primary renderer using ChatGPT's internal `app://-` scheme is attached. Built-in browser tabs, external web pages, DevTools pages, and other renderer targets are rejected before script injection.

## Reporting

Use GitHub's private vulnerability reporting feature for security reports. Do not open a public issue for a suspected vulnerability. Do not include chat content, cookies, credentials, or personal data in a report.

## Release requirements

- Build from reviewed source.
- Sign with an Apple Developer ID Application certificate and Hardened Runtime.
- Notarize through Apple's notary service and staple the ticket.
- Publish a SHA-256 checksum for every release artifact.
- Test on a clean standard user account before release.
