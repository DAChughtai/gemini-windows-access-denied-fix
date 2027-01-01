# Bug report: Gemini for Windows cannot use connected folders ("CreateProcessSecurityEnvironment: Access is denied")

Send Part 1 and Part 2 to Google (use the feedback option in the Gemini app).
Send Part 1 to Microsoft (Feedback Hub > Developer Platform), with the file `psec-deny-junction-repro.ps1`. Feedback Hub posts are public, so read the text for personal data before you post it.

## Environment

| Item | Value |
|---|---|
| Windows | Windows 11 Pro 26H2, build 26300.10253 (Insider) |
| processmodel.dll | 10.0.26100.10248 |
| Gemini app | 1.27.4 |
| GeminiConnector | 1.8.0 |
| Caller token | Standard user, medium integrity, not elevated, not in an AppContainer |
| Connected folder | A project folder on drive D: (NTFS) |

## Summary

The user profile folder contained a file with the name `nul`. Its content (an `ls` error message) is consistent with a Git Bash command such as `ls ... 2>nul`. On Windows, `nul` is a reserved device name.

The Gemini connector adds deny rules for almost all entries directly in the user profile folder. One of these rules was `C:\Users\<user>\nul`. `CreateProcessSecurityEnvironment` rejects that rule with `E_ACCESSDENIED`, so the whole sandbox fails. After we renamed the file, Gemini works.

## Part 1: Confirmed Windows behavior

**Result 1 (the cause in this case).** `CreateProcessSecurityEnvironment` returns `E_ACCESSDENIED` (0x80070005) when an `fs_deny` path ends in the device name `nul` and its parent folder exists. A file with that name does not have to exist.

| `fs_deny` entry | HRESULT |
|---|---|
| `C:\Users\Public\nul` (no such file) | 0x80070005 |
| `C:\Users\<user>\nul` (a real 73-byte file) | 0x80070005 |
| `\\?\C:\Users\<user>\nul` (same file, `\\?\` form) | 0x00000000 |
| `C:\PsecRepro\nul` (parent folder missing) | 0x8007007B |
| `C:\Users\<user>\con`, `aux`, `com1`, `lpt1`, `NUL.txt` | 0x00000000 |

**Result 2 (found during the investigation, not the cause here).** The same error occurs when an `fs_deny` path is a legacy compatibility junction. These junctions have the ACE "Everyone: Deny List folder". Examples: `C:\Users\Default User`, `C:\Documents and Settings`, `C:\Users\<user>\Application Data`. `fs_read_only` and `fs_read_write` on the same junctions succeed.

**Other `fs_deny` errors.** A path whose parent folder does not exist returns 0x80070003. A locked file (`NTUSER.DAT`) returns 0x80070020. These codes suggest that Windows opens each deny target and returns the error from that open. This is an inference.

**Callers tested.** The results are the same from PowerShell 7.7 (packaged), Windows PowerShell 5.1 and Python 3.14.

**Repro.**

1. Run `psec-deny-junction-repro.ps1` in a normal PowerShell window.
2. Read the result. Line 1 returns 0x00000000. Lines 2 and 3 (deny `C:\Users\Default User`, deny `C:\Users\Public\nul`) return 0x80070005.

**Expected result.** The call succeeds, or it returns an error that identifies the path. Now one bad deny rule makes the whole call fail, and the error does not say which rule.

**Not tested.** We did not test other Windows builds.

## Part 2: Gemini connector (confirmed)

**What Gemini shows.** Each file tool fails. `%LOCALAPPDATA%\Gemini\connector.log` shows:

```
Sandbox: chat policy built (85 rules, 1 connected folders).
FileWorker: OS sandbox unavailable for find_by_name: Access is denied.
FileWorker: OS sandbox unavailable for list_dir: Access is denied.
RunCommand: OS sandbox unavailable for this chat: Access is denied.
```

**How we found the cause.**

1. We read the connector's memory (read-only) while a tool call ran. We captured the spec that it sent to `CreateProcessSecurityEnvironment`: schema version 1.1, capability `exeboxTraverse`, 4 read-write paths, 35 read-only paths, 5 enumerate paths and 865 deny paths.
2. We sent the captured spec again from our own process. It failed with 0x80070005. Our copy has the same file paths, capability and UI flags, and a network policy at version 1.1. We did not copy the content of the egress allow list.
3. We tested each of the 865 deny paths alone. Only `C:\Users\<user>\nul` failed. The other 864 paths together succeed.
4. The deny list contained no junctions, so Result 2 is not the cause here.

About 800 of the 865 deny paths are inside the user profile folder. 285 of them are files and folders directly in it, which is almost one rule for each entry. So a stray file in that folder can become a deny rule.

**Verified.** After we renamed the file, the same folder works in a new Gemini chat. `connector.log` shows `list_dir` and `find_by_name` with no sandbox error.

**Requests to Google.**

1. Write deny paths in the `\\?\` form, or skip entries with the name `nul`. In our tests only `nul` failed; `con`, `aux`, `com1` and `lpt1` passed. You can skip all DOS device names as a precaution. In Git Bash or MSYS, `2>nul` makes a real file with the name `nul`.
2. If one deny rule fails, log the path. If the path ends in `nul`, write it in the `\\?\` form and try again. Do not silently drop other deny rules, because that leaves those paths unprotected. The current log says only "Access is denied".
3. Show the failing path in the Gemini error message.

## Fix for the user

Rename the file `C:\Users\<user>\nul`. Use the `\\?\` form of the path, because normal Windows tools cannot open a file with that name. Run this in Command Prompt:

```cmd
ren "\\?\%USERPROFILE%\nul" nul-stray-file.txt
```

`Rename-Item` and `Test-Path` with the `\\?\` path fail in Windows PowerShell 5.1 (tested). They work in PowerShell 7. Step-by-step help is in `gemini-access-denied-troubleshooting.md`.
