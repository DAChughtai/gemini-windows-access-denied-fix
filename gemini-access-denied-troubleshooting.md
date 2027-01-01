# Gemini for Windows: "CreateProcessSecurityEnvironment: Access is denied"

**Short answer:** on my PC, a file with the name `nul` in my user folder stopped the Gemini sandbox. Check your PC for this file. If you find it, rename it, then start a new chat.

Search terms: `CreateProcessSecurityEnvironment`, `Access is denied`, `0x80070005`, `E_ACCESSDENIED`, `GeminiConnector`, `OS sandbox unavailable`, Gemini local folder, Gemini attach folder.

| Item | Tested on |
|---|---|
| Windows | Windows 11 Pro, Insider build 26300.10253 |
| Gemini desktop app | 1.27.4 (GeminiConnector 1.8.0) |
| Date | December 2026 |

## Contents

- [Symptoms](#symptoms)
- [Check for the cause](#check-for-the-cause)
- [Fix](#fix)
- [Why this happens](#why-this-happens)
- [Where the nul file comes from](#where-the-nul-file-comes-from)
- [What did not cause it](#what-did-not-cause-it)
- [If the check finds nothing](#if-the-check-finds-nothing)
- [For developers and app makers](#for-developers-and-app-makers)
- [How I found it](#how-i-found-it)
- [Known limits](#known-limits)

## Symptoms

- You attach a local folder in the Gemini desktop app.
- Each file action in that chat fails with this error: `CreateProcessSecurityEnvironment: Access is denied`.
- The connector log, `%LOCALAPPDATA%\Gemini\connector.log`, shows lines like these:

```text
FileWorker: OS sandbox unavailable for find_by_name: Access is denied.
FileWorker: OS sandbox unavailable for list_dir: Access is denied.
RunCommand: OS sandbox unavailable for this chat: Access is denied.
```

## Check for the cause

This check takes approximately 1 minute. It reads only. It changes nothing.

1. Open Command Prompt: select **Start**, type `cmd`, then select **Command Prompt**.
2. Copy this command, paste it into Command Prompt, then press **Enter**:

   ```cmd
   for %F in ("%USERPROFILE%" "%LOCALAPPDATA%" "%LOCALAPPDATA%\Packages" "%LOCALAPPDATA%\Microsoft" "%LOCALAPPDATA%\Microsoft\Windows" "C:" "C:\Users") do @if exist "\\?\%~F\nul" (echo FOUND: %~F\nul) else (echo OK: %~F)
   ```

   The command checks 7 folders and shows one line for each folder. On my PC, Gemini blocked entries in each of these folders.

3. Check the folder that you attached to Gemini. Replace `D:\path\to\your-folder` with the path of that folder:

   ```cmd
   if exist "\\?\D:\path\to\your-folder\nul" (echo FOUND) else (echo NOT FOUND)
   ```

4. Read the results:
   - If a line shows `FOUND`, go to [Fix](#fix).
   - If all lines show `OK` or `NOT FOUND`, a `nul` file in these folders is not the cause. Go to [If the check finds nothing](#if-the-check-finds-nothing).

> **Note:** `dir` and `Get-ChildItem` show a `nul` file in their lists. But a command that opens, renames or deletes `...\nul` reaches the Windows null device, not the file. The `\\?\` prefix tells Windows to use the path exactly as you wrote it.

## Fix

1. Copy the path from the `FOUND` line, for example `C:\Users\you\nul`.
2. Run this command in Command Prompt. Replace the example path with your path. The command renames the file. It deletes nothing.

   ```cmd
   ren "\\?\C:\Users\you\nul" nul-stray-file.txt
   ```

3. If Command Prompt shows `A duplicate file name exists`, run the command again with a different new name, for example `nul-stray-file-2.txt`.
4. Do the [check](#check-for-the-cause) again. Every line must show `OK` or `NOT FOUND`.
5. In Gemini, start a new chat. Attach your folder again.
6. If the error continues, close Gemini, then open it again.
7. If the error still continues, restart the PC.

You can open `nul-stray-file.txt` in Notepad to see which command wrote it. After that, you can delete it.

### PowerShell version

Use these commands if you prefer PowerShell. They work in Windows PowerShell 5.1 and in PowerShell 7.

Check:

```powershell
"$env:USERPROFILE","$env:LOCALAPPDATA","$env:LOCALAPPDATA\Packages","$env:LOCALAPPDATA\Microsoft","$env:LOCALAPPDATA\Microsoft\Windows","C:","C:\Users" | ForEach-Object { if ([IO.File]::Exists("\\?\$_\nul")) { "FOUND: $_\nul" } else { "OK: $_" } }
```

Rename (this example is for the user folder):

```powershell
[IO.File]::Move("\\?\$env:USERPROFILE\nul", "\\?\$env:USERPROFILE\nul-stray-file.txt")
```

For a different folder, replace `$env:USERPROFILE` with that folder in both places.

> **Caution:** do not use `Test-Path` for this check. In my tests, `Test-Path` returned `False` while the file existed. It did this in Windows PowerShell 5.1 with the `\\?\` prefix, and in both versions without it.

## Why this happens

Gemini runs its file tools inside a Windows sandbox. For each chat, Gemini sends Windows a list of rules for that sandbox. The rules tell Windows which folders the tools can read, which they can write, and which paths they must not open.

When I captured that list on my PC, it had 865 "block" rules. About 800 of them were inside my user folder. 285 were the files and folders directly in it, which is almost one rule for each entry. Most of the others were entries of folders such as `AppData\Local`. So a stray file in one of these folders can become a block rule. The `nul` file in my user folder did.

Windows refuses a block rule for a path that ends in `\nul`. One refused rule makes Windows refuse the whole sandbox. Gemini then shows "Access is denied", and it does not say which rule failed.

I think that is why this was so hard to see. The error points at security, so I looked at the firewall and permissions first. The real problem was one 73-byte text file.

## Where the nul file comes from

- In Command Prompt, `nul` is the null device. A command such as `dir 2>nul` sends its output nowhere and makes no file.
- In Git Bash, `nul` is an ordinary file name. A command such as `ls missing-file 2>nul` makes a real file with the name `nul`. I tested this: the new file held the `ls` error message.
- My stray file held one line of `ls` error output, in the same format. So a Git Bash command most likely wrote it. Some AI coding tools on Windows run their commands through Git Bash.

To stop the file from coming back:

1. In Git Bash, send unwanted output to `/dev/null`, not to `nul`.
2. If an AI coding tool runs commands on your PC, add this line to its instructions file. Examples of this file are `CLAUDE.md` and `AGENTS.md`.

   ```text
   In Bash, redirect unwanted output to /dev/null, never to nul.
   ```

3. If the Gemini error comes back, do the [check](#check-for-the-cause) again first.

## What did not cause it

| Suspect | Result on my PC |
|---|---|
| Windows Firewall | Not involved. The sandbox call does not use the network. |
| Folder permissions | Not the cause. The same folder works after the fix. |
| Admin rights | Not the cause. The Gemini helper ran as a standard user. |
| Defender Controlled folder access and attack surface reduction rules | Off on my PC, with no block events. |
| The Windows Insider build | Not broken in general. The same Windows call worked from PowerShell and Python on this build when the rules had no `nul` path. I did not test whether other builds also refuse `nul`. |

## If the check finds nothing

Other causes are possible. I did not test all of them.

- **Legacy junction folders.** Windows also refuses a block rule on an old compatibility folder, such as `C:\Users\Default User`. The block list on my PC had no such folders, so this was not my cause.
- **Do not delete or change those compatibility folders.** Older programs use them.
- **Send feedback to Google.** Use the feedback option in the Gemini app. Include the error text and the lines from `connector.log`. Remove personal names and paths from the log lines before you send them.
- **Use a workaround.** Make a ZIP file of the folder, then upload the ZIP file to the chat.

## For developers and app makers

`CreateProcessSecurityEnvironment` (in `processmodel.dll`) takes a FlatBuffers spec. These results came from that call on build 26300.10253, with `processmodel.dll` 10.0.26100.10248. Each row is one `fs_deny` entry:

| `fs_deny` entry | HRESULT |
|---|---|
| `C:\Users\Public\nul` (no such file) | `0x80070005` |
| `C:\Users\<user>\nul` (a real file) | `0x80070005` |
| `\\?\C:\Users\<user>\nul` (same file) | `0x00000000` |
| `C:\Users\<user>\con`, `aux`, `com1`, `lpt1`, `NUL.txt` | `0x00000000` |
| `C:\Users\Default User` (legacy junction) | `0x80070005` |
| A path whose parent folder does not exist | `0x80070003` |
| A locked file, such as `NTUSER.DAT` | `0x80070020` |

The results were the same from PowerShell 7, Windows PowerShell 5.1 and Python 3.14.

Suggested changes for apps that build these specs:

1. Write deny paths in the `\\?\` form, or skip entries with the name `nul`.
2. If the call fails, find the failing rule. If it ends in `nul`, write it in the `\\?\` form and try again. Do not silently drop other deny rules, because that leaves those paths unprotected.
3. Log the failing path, and show it in the error message.

To reproduce the Windows behavior, run [`psec-deny-junction-repro.ps1`](psec-deny-junction-repro.ps1) in a normal PowerShell window. It creates no files. Line 1 returns `0x00000000`. Lines 2 and 3 return `0x80070005`. The full report is in [`gemini-sandbox-bug-report.md`](gemini-sandbox-bug-report.md).

## How I found it

My first guess was a bug in my Insider build. That guess was wrong.

I tried each idea one at a time:

1. I called the same Windows sandbox function from PowerShell and Python. It worked. So the function was not broken in general.
2. I guessed that some folder in Gemini's block list was the problem. The first suspects were the legacy junction folders. That guess was also wrong.
3. While Gemini failed, I read the rule list from the memory of the Gemini helper. This was read-only.
4. I sent that exact list to Windows myself. It failed with the same error.
5. I tested the 865 block rules one at a time. Only one failed: `C:\Users\<me>\nul`.

I renamed the file, and Gemini worked in the next chat. The lesson I keep: capture what the app really sends before I trust any theory, mine included.

## Known limits

**Caveats** (decision: if you see this Gemini error, should you rename a `nul` file that the check finds?)

- I tested one PC, one Windows build and one Gemini version. If your build or Gemini version is different, the cause can be different. The check is still safe, because it changes nothing.
- I tested only a `nul` file directly in the user folder. The check also looks in other folders, because Gemini blocked entries there too. I did not test a `nul` file in those folders.
- I did not test whether you must close Gemini or restart the PC after the rename. On my PC, a new chat was enough.

**Coverage:** 1 PC, 1 cause confirmed by replay and by fix. Other causes of the same error are not ruled out.
**Confidence:** high that this was the cause on my PC. Medium that it is the cause on yours, until someone confirms it on a second PC or another Windows build.
