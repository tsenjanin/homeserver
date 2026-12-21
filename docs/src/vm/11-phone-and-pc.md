# Phone and PC over Tailscale

## Phone

Install Tailscale, log in with the same account, switch it on. `nas` appears in the device list.

- Forgejo: open `http://nas.<tailnet>.ts.net:3000` in the phone's browser and log in. (`http://nas:3000` usually works too.)
- Cockpit: `https://nas.<tailnet>.ts.net:9090`; accept the certificate warning and log in with your VM user.
- Alerts: `sudo systemctl start notify-failure@phone-test.service` on the VM sends one to the ntfy app.
- Switch Tailscale off on the phone: Forgejo must stop loading.

## PC

With Tailscale on, log in to Forgejo at `http://nas.<tailnet>.ts.net:3000`, change the temporary password, add your PC's SSH public key (**Settings › SSH / GPG Keys**), create a test repo, then on the PC:

```bash
git clone ssh://git@nas.<tailnet>.ts.net:2222/<your-name>/<repo>.git
```

```bash
cd <repo>
```

```bash
echo hello > README.md
```

```bash
git add README.md
```

```bash
git commit -m test
```

```bash
git push
```

On the VM the push lands in the git subvolume:

```bash
ls /tank/git/forgejo/repositories/<your-name>/
```

## Network drive (PC and phone)

Address `\\nas.<tailnet>.ts.net\files` on Windows, `smb://nas.<tailnet>.ts.net/files` everywhere else. Log in with your VM user name and the Samba password.

- Windows: File Explorer › This PC › **Map network drive**, tick *Reconnect at sign-in* and *Connect using different credentials*.
- macOS: Finder › Go › **Connect to Server**.
- Linux, KDE: Dolphin › Network › **Add Network Folder**, type *Microsoft Windows network drive*, server `nas.<tailnet>.ts.net`, folder `files`.
- Linux, GNOME: Files › **Other Locations**, then *Connect to Server*.
- iPhone/iPad: Files › **⋯ › Connect to Server**, then *Registered User*.
- Android: there's no built-in SMB client; use a file manager that supports SMB, such as Material Files (open source).

Copy a file onto the drive from the PC and open it on the phone. On the VM it lands in `/tank/files/share`:

```bash
ls -l /tank/files/share
```
