# Contributing

Thanks for helping improve Persian bidirectional text support on macOS.

## Before opening an issue

- Use the latest release.
- Confirm that ChatGPT is installed at `/Applications/ChatGPT.app`.
- Describe the exact mixed Persian/English text that reproduces the problem.
- Never include chat content, cookies, access tokens, passwords, or personal information.
- A cropped screenshot is welcome after sensitive information is removed.

## Development

Requirements: macOS 14 or newer, Xcode command-line tools, and Node.js.

```sh
./test.sh
./build-release.sh
```

Pull requests should keep code blocks LTR, avoid network listeners and telemetry, preserve the trusted-surface restriction, and include a regression test for behavior changes.

## Security reports

Do not open a public issue for a security vulnerability. Use GitHub's private vulnerability reporting feature after it is enabled for the repository.
