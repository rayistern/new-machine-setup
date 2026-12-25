# Windows: the owner's preferences and what we learned

For the next Windows setup. All of this has been done once, unless marked otherwise.
Claude does it; the owner only clicks what is listed under "Owner clicks". Look before changing, and back
up the old settings first (last time: `Documents\windows-cleanup-backup`).

## Do these

**Apps**
- Remove trial antivirus (Norton) first, through its own uninstaller. It deleted this kit's `setup.ps1`.
- Update winget ("App Installer") before installing. An old version makes Store apps such as WhatsApp fail.
- Besides the `setup.ps1` list, install EARLY: `winget install --id Timeular.EARLY`.
- Remove: Outlook, Solitaire, News, Clipchamp, To Do, Power Automate, Feedback Hub, Family, Dev Home,
  Mixed Reality Link. Ask about: maker extras, Google Play Games, Teams, Xbox. Keep Office and OneDrive.

**Brave**
- Sync everything, using a code passed through a temporary 1Password note. Delete the note afterwards.
- Make it the default browser (Settings > Default apps > Brave > Set default).
- Web apps come over with sync but aren't installed. Open each once with
  `brave.exe --profile-directory=Default --app-id=<id>`; that installs it and makes a shortcut. IDs are listed on `brave://apps`.
  Wanted: Gmail, Google Calendar, Google Chat, Messages and the synced work apps.
- Extensions keep their on/off state from the old laptop, so the Claude extension arrives switched off.

**Sign-ins**
- Add every Google account to Brave first. Other sites depend on them.
- Before "Continue with Google", check which account 1Password has for that site. The wrong one can create
  a new, empty account.

**Desktop, startup and behaviour**
- Desktop icons: Brave, the web apps, WhatsApp, Slack, 1Password, EARLY, Tabby, Firefox, OBS.
- Open at sign-in: Brave, Gmail, Google Calendar, EARLY and Tabby (shortcuts in `shell:startup`), plus WhatsApp,
  Slack and 1Password (their own setting). Also `browser-keys.ahk`. Not Docker.
- Shake to minimize off: `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced`, `DisallowShaking` = 1.
- Edge off the taskbar and out of startup. Widgets, app suggestions, Start recommendations and web results in search off.
  Search box as an icon.
- Closing the lid does nothing. Never sleep when plugged in; on battery, sleep after 60 minutes.
- Check that the time zone matches the old laptop's.

**Tabby and SSH**
- Reuse the old Tabby config, with these changes for Windows: agent path `\\.\pipe\openssh-ssh-agent`, no private key path, and
  `tabby-tmux` run through Git Bash with `ssh` pointed at `C:\Windows\System32\OpenSSH\ssh.exe`.
- Copy `~/.ssh/config` without its `IdentityAgent` line. Check the server's fingerprint against the old Tabby
  config before trusting it. Windows' `ssh-keyscan` returned nothing; Git's version worked.
- Install the fonts from the bundle. DejaVu Sans Mono isn't in it, so Tabby uses Consolas.

## Owner clicks

- **F keys:** press **Fn + Esc** once so F1 to F12 work without Fn. Test with F5 in Brave. On MSI laptops this comes
  from the manual and isn't confirmed yet; MSI Center S has no setting for it.
- Turn on the Claude extension in Brave (`brave://extensions`) and sign in to it.
- 1Password approvals, passwords, security codes, and the WhatsApp QR code.
- Night light (Settings > System > Display), to replace Redshift.
- Taskbar and Start pins: right-click > Pin.

## Don't bother

- **Scripted Start or taskbar layouts:** the policy isn't supported on Windows Home, and Windows blocks scripts from changing pins.
- **BIOS updates without a reason:** read the release notes first.
- **Turning BitLocker off to shrink Windows:** it shrank fine with BitLocker on.

## The same wishes on Linux (Phase B)

F keys without Fn, the same apps opening at sign-in, the same web apps, lid closed keeps running, Brave as default,
warmer screen in the evening.
