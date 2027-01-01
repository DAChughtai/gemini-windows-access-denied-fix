# Gemini for Windows: "CreateProcessSecurityEnvironment: Access is denied"

A stray file with the name `nul` can stop the Gemini desktop app from using attached local folders on Windows. This repository has the fix and the evidence.

| File | Content |
|---|---|
| [gemini-access-denied-troubleshooting.md](gemini-access-denied-troubleshooting.md) | Step-by-step guide: check for the file, fix the error, stop the file from coming back. Start here. |
| [gemini-sandbox-bug-report.md](gemini-sandbox-bug-report.md) | Technical bug report for Google and Microsoft. |
| [psec-deny-junction-repro.ps1](psec-deny-junction-repro.ps1) | Minimal PowerShell script that reproduces the Windows behavior. It creates no files. |

Tested on Windows 11 Insider build 26300.10253 with Gemini desktop 1.27.4, December 2026.

## Author

Dan Chughtai

- GitHub: [DAChughtai](https://github.com/DAChughtai)
- LinkedIn: [dan-chughtai](https://www.linkedin.com/in/dan-chughtai)
- Google Developer profile: [g.dev/dachughtai](https://g.dev/dachughtai)

## License

Copyright © 2026 Dan Chughtai.

- The script, `psec-deny-junction-repro.ps1`, is under the [MIT License](LICENSE).
- The guide, the bug report and this README are under [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/). You can share and adapt them if you credit the author.
