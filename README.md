# Gemini for Windows: "CreateProcessSecurityEnvironment: Access is denied"

A stray file with the name `nul` can stop the Gemini desktop app from using attached local folders on Windows. This repository has the fix and the evidence.

## Quick check and fix

1. Open Command Prompt and run this command. It only reads, and changes nothing.

   ```cmd
   for %F in ("%USERPROFILE%" "%LOCALAPPDATA%" "%LOCALAPPDATA%\Packages" "%LOCALAPPDATA%\Microsoft" "%LOCALAPPDATA%\Microsoft\Windows" "C:" "C:\Users") do @if exist "\\?\%~F\nul" (echo FOUND: %~F\nul) else (echo OK: %~F)
   ```

2. If a line shows `FOUND`, rename that file. Replace the example path with your path. This deletes nothing.

   ```cmd
   ren "\\?\C:\Users\you\nul" nul-stray-file.txt
   ```

3. In Gemini, start a new chat and attach your folder again.

If every line shows `OK`, or the error continues, use the [full guide](gemini-access-denied-troubleshooting.md). It also checks the folder that you attached, and shows how to stop the file from coming back.

I reported the Windows behavior to Microsoft in [microsoft/mxc issue 2071](https://github.com/microsoft/mxc/issues/2071).

## Files

| File | Content |
|---|---|
| [gemini-access-denied-troubleshooting.md](gemini-access-denied-troubleshooting.md) | Step-by-step guide: check for the file, fix the error, stop the file from coming back. Start here. |
| [gemini-sandbox-bug-report.md](gemini-sandbox-bug-report.md) | Technical bug report for Google and Microsoft. |
| [psec-deny-junction-repro.ps1](psec-deny-junction-repro.ps1) | Minimal PowerShell script that reproduces the Windows behavior. It creates no files. |

Tested on Windows 11 Insider build 26300.10253 with Gemini desktop 1.27.4, December 2026.

## Author

Danial Chughtai

- GitHub: [DAChughtai](https://github.com/DAChughtai)
- LinkedIn: [dan-chughtai](https://www.linkedin.com/in/dan-chughtai)
- Google Developer profile: [g.dev/dachughtai](https://g.dev/dachughtai)

## License

Copyright © 2026 Danial Chughtai.

- The script, `psec-deny-junction-repro.ps1`, is under the [MIT License](LICENSE).
- The guide, the bug report and this README are under [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/). You can share and adapt them if you credit the author.
